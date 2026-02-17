import { serve } from "https://deno.land/std@0.181.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

type ReviewResult = {
  recommendation: "approve" | "reject" | "needs_review";
  score: number;
  reason: string;
};

type ReviewPayload = {
  submission_id?: string;
  submission?: Record<string, unknown>;
  bulk?: boolean;
  mode?: string;
  limit?: number;
  ids?: string[];
  force?: boolean;
};

const GEO_BOUNDS = {
  minLat: 14.74,
  maxLat: 14.88,
  minLng: 120.9,
  maxLng: 121.02,
};

const CHAIN_KEYWORDS = [
  "jollibee",
  "mcdonald",
  "mcdo",
  "kfc",
  "chowking",
  "mang inasal",
  "greenwich",
  "pizza hut",
  "dominos",
  "burger king",
  "wendy",
  "shakey",
  "starbucks",
  "dunkin",
  "krispy kreme",
  "bonchon",
  "samgyupsal",
  "max's",
  "goldilocks",
  "red ribbon",
  "barcino",
];

const APPROVE_THRESHOLD = Number(Deno.env.get("AI_APPROVE_THRESHOLD") ?? "85");
const REJECT_THRESHOLD = Number(Deno.env.get("AI_REJECT_THRESHOLD") ?? "30");

serve(async (req) => {
  if (req.method !== "POST") {
    return new Response("Method not allowed", { status: 405 });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const internalToken = Deno.env.get("AI_REVIEW_INTERNAL_TOKEN");
  const geminiKey = Deno.env.get("GEMINI_API_KEY");
  const geminiModel = Deno.env.get("GEMINI_MODEL") ?? "gemini-2.5-flash";

  if (!supabaseUrl || !anonKey || !geminiKey) {
    return new Response("Missing server configuration", { status: 500 });
  }

  const headerToken = req.headers.get("X-Review-Token") ?? "";
  const isInternal =
    Boolean(internalToken) && internalToken === headerToken && Boolean(serviceRoleKey);

  const authHeader = req.headers.get("Authorization") ?? "";
  const supabase = createClient(
    supabaseUrl,
    isInternal ? serviceRoleKey! : anonKey,
    {
      global: isInternal ? {} : { headers: { Authorization: authHeader } },
    },
  );

  if (!isInternal) {
    const { data: authData, error: authError } = await supabase.auth.getUser();
    if (authError || !authData?.user) {
      return new Response("Unauthorized", { status: 401 });
    }

    const { data: profile, error: profileError } = await supabase
      .from("user_profiles")
      .select("role")
      .eq("id", authData.user.id)
      .maybeSingle();

    if (profileError || !profile || !["admin", "editor"].includes(profile.role)) {
      return new Response("Forbidden", { status: 403 });
    }
  }

  let payload: ReviewPayload;
  try {
    payload = await req.json();
  } catch {
    return new Response("Invalid JSON", { status: 400 });
  }

  const submissionId = payload.submission_id;
  let submission = payload.submission;
  const forceReview = payload.force === true;
  const isBulk =
    payload.bulk === true ||
    payload.bulk === "true" ||
    payload.mode === "bulk" ||
    (Object.prototype.hasOwnProperty.call(payload, "bulk") &&
      payload.bulk !== false);

  if (isBulk) {
    const { reviewedCount, skippedCount } = await runBulkReview(
      supabase,
      {
        limit: payload.limit,
        ids: payload.ids,
        force: payload.force,
      },
      geminiKey,
      geminiModel,
      {
        approveThreshold: APPROVE_THRESHOLD,
        rejectThreshold: REJECT_THRESHOLD,
      },
    );
    return jsonResponse({
      recommendation: "needs_review",
      score: reviewedCount,
      reason: `Reviewed ${reviewedCount}, skipped ${skippedCount}.`,
    });
  }

  if (!submission && submissionId) {
    const { data: fetched, error: submissionError } = await supabase
      .from("restaurant_submissions")
      .select("*")
      .eq("id", submissionId)
      .maybeSingle();

    if (submissionError || !fetched) {
      return new Response("Submission not found", { status: 404 });
    }
    submission = fetched;
  }

  if (!submission) {
    return new Response("submission_id or submission required", { status: 400 });
  }

  const existingRecommendation = submission.ai_recommendation as
    | string
    | null
    | undefined;
  const existingScore = Number(submission.ai_score);
  if (
    !forceReview &&
    existingRecommendation &&
    Number.isFinite(existingScore)
  ) {
    return jsonResponse({
      recommendation: normalizeRecommendation(existingRecommendation),
      score: clampScore(existingScore),
      reason: (submission.ai_reason as string | undefined) ??
        "AI review already exists.",
    });
  }

  const missing = findMissingFields(submission);
  if (missing.length > 0) {
    const reason = `Missing fields: ${missing.join(", ")}.`;
    await writeResult(
      supabase,
      submissionId,
      {
        recommendation: "needs_review",
        score: 45,
        reason,
      },
      geminiModel,
    );
    if (submissionId) {
      await markNeedsDetails(
        supabase,
        submissionId,
        reason,
        "ai",
      );
    }
    return jsonResponse({
      recommendation: "needs_review",
      score: 45,
      reason,
    });
  }

  const hardReject = buildHardReject(submission);
  if (hardReject) {
    await writeResult(supabase, submissionId, {
      recommendation: "reject",
      score: 0,
      reason: hardReject,
    }, geminiModel);
    if (submissionId) {
      await callRejectSubmission(
        supabase,
        submissionId,
        `Auto-rejected by rules: ${hardReject}`,
        "ai",
      );
    }

    return jsonResponse({
      recommendation: "reject",
      score: 0,
      reason: hardReject,
    });
  }

  const isChain = isLikelyChain((submission.name as string | null) ?? "");

  const prompt = `You are reviewing a proposed eatery for HungryPath (Sta. Maria, Bulacan).

Rules:
- Approve if the submission looks like a real eatery with valid coords in Sta. Maria, even if it is a chain.
- Reject only if the data is clearly invalid, duplicated, outside Sta. Maria, or not a dining place.
- Use needs_review for uncertain cases.
- Prefer independent/local spots over large chains, but do not reject solely for being a chain.

Return ONLY JSON:
{"recommendation":"approve|reject|needs_review","score":0-100,"reason":"short reason"}

Submission:
- name: ${submission.name ?? ""}
- address: ${submission.address ?? ""}
- cuisine: ${submission.cuisine ?? ""}
- phone: ${submission.phone ?? ""}
- open_time: ${submission.open_time ?? ""}
- close_time: ${submission.close_time ?? ""}
- latitude: ${submission.latitude ?? ""}
- longitude: ${submission.longitude ?? ""}
- notes: ${submission.submitter_notes ?? ""}
- is_chain: ${isChain ? "yes" : "no"}`;

  const geminiResponse = await fetch(
    `https://generativelanguage.googleapis.com/v1beta/models/${geminiModel}:generateContent?key=${geminiKey}`,
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        contents: [{ role: "user", parts: [{ text: prompt }] }],
      }),
    },
  );

  if (!geminiResponse.ok) {
    return new Response("Gemini request failed", { status: 502 });
  }

  const geminiPayload = await geminiResponse.json();
  const text =
    geminiPayload?.candidates?.[0]?.content?.parts?.[0]?.text ?? "";
  const parsed = safeParseResult(text);

  await writeResult(supabase, submissionId, parsed, geminiModel);
  if (submission) {
    await applyAutoDecision(
      supabase,
      submission,
      submissionId,
      parsed,
      geminiModel,
      {
        approveThreshold: APPROVE_THRESHOLD,
        rejectThreshold: REJECT_THRESHOLD,
      },
    );
  }

  return jsonResponse(parsed);
});

async function writeResult(
  supabase: ReturnType<typeof createClient>,
  submissionId: string | undefined,
  result: ReviewResult,
  model: string,
) {
  if (!submissionId) return;
  await supabase
    .from("restaurant_submissions")
    .update({
      ai_recommendation: result.recommendation,
      ai_score: result.score,
      ai_reason: result.reason,
      ai_reviewed_at: new Date().toISOString(),
      ai_model: model,
    })
    .eq("id", submissionId);
}

function jsonResponse(result: ReviewResult) {
  return new Response(JSON.stringify(result), {
    headers: { "Content-Type": "application/json" },
  });
}

function findMissingFields(submission: Record<string, unknown>) {
  const submissionType = (submission.submission_type as string | null) ?? "new";
  if (submissionType !== "new") return [];

  const missing: string[] = [];
  const name = (submission.name as string | null) ?? "";
  const address = (submission.address as string | null) ?? "";
  const cuisine = (submission.cuisine as string | null) ?? "";
  const phone = (submission.phone as string | null) ?? "";
  const openingHours = (submission.opening_hours as string | null) ?? "";
  const openTime = (submission.open_time as string | null) ?? "";
  const closeTime = (submission.close_time as string | null) ?? "";
  const lat = Number(submission.latitude);
  const lng = Number(submission.longitude);

  if (!name.trim()) missing.push("name");
  if (!address.trim()) missing.push("address");
  if (!cuisine.trim()) missing.push("cuisine");
  if (!phone.trim()) missing.push("phone");
  if (!openingHours.trim()) {
    if (!openTime.trim()) missing.push("open_time");
    if (!closeTime.trim()) missing.push("close_time");
  }
  if (!Number.isFinite(lat)) missing.push("latitude");
  if (!Number.isFinite(lng)) missing.push("longitude");
  return missing;
}

function buildHardReject(submission: Record<string, unknown>) {
  const submissionType = (submission.submission_type as string | null) ?? "new";
  const isNew = submissionType === "new";
  const name = (submission.name as string | null) ?? "";
  const lat = Number(submission.latitude);
  const lng = Number(submission.longitude);

  if (isNew && !name.trim()) return "Missing name.";
  if (!Number.isFinite(lat) || !Number.isFinite(lng)) {
    return isNew ? "Missing or invalid coordinates." : null;
  }
  if (!withinBounds(lat, lng)) {
    return "Outside Sta. Maria bounds.";
  }
  return null;
}

function withinBounds(lat: number, lng: number) {
  return (
    lat >= GEO_BOUNDS.minLat &&
    lat <= GEO_BOUNDS.maxLat &&
    lng >= GEO_BOUNDS.minLng &&
    lng <= GEO_BOUNDS.maxLng
  );
}

function isLikelyChain(name: string) {
  const normalized = name.toLowerCase();
  return CHAIN_KEYWORDS.some((keyword) => normalized.includes(keyword));
}

function safeParseResult(text: string): ReviewResult {
  const jsonMatch = text.match(/\{[\s\S]*\}/);
  if (!jsonMatch) {
    return {
      recommendation: "needs_review",
      score: 50,
      reason: "AI response missing JSON.",
    };
  }

  try {
    const parsed = JSON.parse(jsonMatch[0]);
    const recommendation = normalizeRecommendation(parsed.recommendation);
    const score = clampScore(parsed.score);
    const reason = typeof parsed.reason === "string" && parsed.reason.trim()
      ? parsed.reason.trim()
      : "AI did not provide a reason.";
    return { recommendation, score, reason };
  } catch {
    return {
      recommendation: "needs_review",
      score: 50,
      reason: "AI response not parseable.",
    };
  }
}

async function applyAutoDecision(
  supabase: ReturnType<typeof createClient>,
  submission: Record<string, unknown>,
  submissionId: string | undefined,
  result: ReviewResult,
  model: string,
  thresholds: { approveThreshold: number; rejectThreshold: number },
) {
  if (!submissionId) return;
  const status = (submission.status as string | null) ?? "pending";
  if (status !== "pending" && status !== "needs_details") return;
  const needsDetails = status === "needs_details";

  const shouldApprove =
    result.recommendation === "approve" &&
    result.score >= thresholds.approveThreshold;
  const shouldReject =
    result.recommendation === "reject" &&
    result.score <= thresholds.rejectThreshold;

  if (shouldApprove && !needsDetails) {
    const approval = await callApproveSubmission(
      supabase,
      submissionId,
      submission,
      `Auto-approved by AI. ${result.reason}`,
      "ai",
    );
    if (!approval.success) {
      await updateSubmissionNote(
        supabase,
        submissionId,
        `AI approve failed: ${approval.error ?? "unknown error"}`,
      );
      return;
    }
    return;
  }

  if (shouldReject) {
    await callRejectSubmission(
      supabase,
      submissionId,
      `Auto-rejected by AI. ${result.reason}`,
      "ai",
    );
  }
}

async function callApproveSubmission(
  supabase: ReturnType<typeof createClient>,
  submissionId: string,
  payload: Record<string, unknown>,
  reviewNotes: string,
  reviewSource: string,
) {
  const { data, error } = await supabase.rpc("approve_submission", {
    p_submission_id: submissionId,
    p_payload: payload,
    p_review_notes: reviewNotes,
    p_review_source: reviewSource,
  });
  if (error) {
    console.error("AI approval RPC failed", error);
    return { success: false, error: error.message };
  }
  const result = data as { restaurant_id?: number } | null;
  return { success: true, restaurantId: result?.restaurant_id ?? null };
}

async function callRejectSubmission(
  supabase: ReturnType<typeof createClient>,
  submissionId: string,
  reviewNotes: string,
  reviewSource: string,
) {
  const { error } = await supabase.rpc("reject_submission", {
    p_submission_id: submissionId,
    p_review_notes: reviewNotes,
    p_review_source: reviewSource,
  });
  if (error) {
    console.error("AI reject RPC failed", error);
  }
}

async function markNeedsDetails(
  supabase: ReturnType<typeof createClient>,
  submissionId: string,
  reviewNotes: string,
  reviewSource: string,
) {
  const { error } = await supabase.rpc("mark_submission_needs_details", {
    p_submission_id: submissionId,
    p_review_notes: reviewNotes,
    p_review_source: reviewSource,
  });
  if (error) {
    console.error("AI needs-details RPC failed", error);
  }
}

async function updateSubmissionNote(
  supabase: ReturnType<typeof createClient>,
  submissionId: string,
  note: string,
) {
  const { error } = await supabase
    .from("restaurant_submissions")
    .update({
      review_notes: note,
    })
    .eq("id", submissionId);
  if (error) {
    console.error("Failed to update review note", error);
  }
}

async function runBulkReview(
  supabase: ReturnType<typeof createClient>,
  options: { limit?: number; ids?: string[]; force?: boolean },
  geminiKey: string,
  geminiModel: string,
  thresholds: { approveThreshold: number; rejectThreshold: number },
) {
  const limit = Math.max(1, Math.min(50, options.limit ?? 50));
  const forceReview = options.force === true;
  let query = supabase
    .from("restaurant_submissions")
    .select("*")
    .in("status", ["pending", "needs_details"])
    .order("created_at", { ascending: false })
    .limit(limit);

  if (options.ids && options.ids.length > 0) {
    query = query.in("id", options.ids);
  }

  const { data, error } = await query;
  if (error || !data) {
    return { reviewedCount: 0, skippedCount: 0 };
  }

  const pending = data as Record<string, unknown>[];
  const toReview: Record<string, unknown>[] = [];
  let reviewedCount = 0;
  let skippedCount = 0;

  for (const finalEntry of pending) {
    const existingRecommendation = finalEntry.ai_recommendation as
      | string
      | null
      | undefined;
    const existingScore = Number(finalEntry.ai_score);
    if (
      !forceReview &&
      existingRecommendation &&
      Number.isFinite(existingScore) &&
      (existingRecommendation === "approve" ||
        existingRecommendation === "reject" ||
        existingRecommendation === "needs_review")
    ) {
      await applyAutoDecision(
        supabase,
        finalEntry,
        (finalEntry.id as string | undefined) ?? "",
        {
          recommendation: existingRecommendation,
          score: clampScore(existingScore),
          reason: (finalEntry.ai_reason as string | undefined) ??
            "AI review already exists.",
        },
        geminiModel,
        thresholds,
      );
      reviewedCount += 1;
      continue;
    }

    const hardReject = buildHardReject(finalEntry);
    const submissionId = (finalEntry.id as string | undefined) ?? "";
    if (hardReject && submissionId) {
      const result: ReviewResult = {
        recommendation: "reject",
        score: 0,
        reason: hardReject,
      };
      await writeResult(
        supabase,
        submissionId,
        result,
        geminiModel,
      );
      await callRejectSubmission(
        supabase,
        submissionId,
        `Auto-rejected by rules: ${hardReject}`,
        "ai",
      );
      reviewedCount += 1;
    } else {
      const missing = findMissingFields(finalEntry);
      if (missing.length > 0 && submissionId) {
        const reason = `Missing fields: ${missing.join(", ")}.`;
        await writeResult(
          supabase,
          submissionId,
          {
            recommendation: "needs_review",
            score: 45,
            reason,
          },
          geminiModel,
        );
        await markNeedsDetails(
          supabase,
          submissionId,
          reason,
          "ai",
        );
        reviewedCount += 1;
      } else {
        toReview.push(finalEntry);
      }
    }
  }

  const chunks = chunkArray(toReview, 8);
  for (const chunk of chunks) {
    if (chunk.length === 0) continue;
    const submissionMap = new Map(
      chunk.map((entry) => [(entry.id as string) ?? "", entry]),
    );
    const prompt = buildBulkPrompt(chunk);
    const geminiResponse = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${geminiModel}:generateContent?key=${geminiKey}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          contents: [{ role: "user", parts: [{ text: prompt }] }],
        }),
      },
    );

    if (!geminiResponse.ok) {
      skippedCount += chunk.length;
      continue;
    }

    const geminiPayload = await geminiResponse.json();
    const text =
      geminiPayload?.candidates?.[0]?.content?.parts?.[0]?.text ?? "";
    const parsed = safeParseBulk(text, chunk);

    for (const result of parsed) {
      await writeResult(
        supabase,
        result.submissionId,
        {
          recommendation: result.recommendation,
          score: result.score,
          reason: result.reason,
        },
        geminiModel,
      );
      const original = submissionMap.get(result.submissionId);
      if (original) {
        await applyAutoDecision(
          supabase,
          original,
          result.submissionId,
          {
            recommendation: result.recommendation,
            score: result.score,
            reason: result.reason,
          },
          geminiModel,
          thresholds,
        );
      }
      reviewedCount += 1;
    }
  }

  return { reviewedCount, skippedCount };
}

function buildBulkPrompt(submissions: Record<string, unknown>[]) {
  const payload = submissions.map((entry) => {
    const name = (entry.name as string | null) ?? "";
    const address = (entry.address as string | null) ?? "";
    const cuisine = (entry.cuisine as string | null) ?? "";
    const lat = entry.latitude ?? "";
    const lng = entry.longitude ?? "";
    const notes = (entry.submitter_notes as string | null) ?? "";
    const isChain = isLikelyChain(name);
    return {
      id: entry.id,
      name,
      address,
      cuisine,
      latitude: lat,
      longitude: lng,
      notes,
      is_chain: isChain ? "yes" : "no",
    };
  });

  return `Review these eatery submissions for HungryPath (Sta. Maria, Bulacan).

Rules:
- Approve if the submission looks like a real eatery with valid coords in Sta. Maria, even if it is a chain.
- Reject only if the data is clearly invalid, duplicated, outside Sta. Maria, or not a dining place.
- Use needs_review for uncertain cases.
- Prefer independent/local spots over large chains, but do not reject solely for being a chain.

Return ONLY JSON array:
[{\"id\":\"...\",\"recommendation\":\"approve|reject|needs_review\",\"score\":0-100,\"reason\":\"short reason\"}]

Submissions:
${JSON.stringify(payload)}`;
}

function safeParseBulk(
  text: string,
  originals: Record<string, unknown>[],
) {
  const arrayMatch = text.match(/\[[\s\S]*\]/);
  if (!arrayMatch) {
    return originals.map((entry) => ({
      submissionId: (entry.id as string) ?? "",
      recommendation: "needs_review" as const,
      score: 50,
      reason: "AI response missing JSON array.",
    }));
  }

  try {
    const parsed = JSON.parse(arrayMatch[0]);
    if (!Array.isArray(parsed)) {
      throw new Error("Not array");
    }
    return parsed.map((item) => ({
      submissionId: typeof item.id === "string" ? item.id : "",
      recommendation: normalizeRecommendation(item.recommendation),
      score: clampScore(item.score),
      reason: typeof item.reason === "string" && item.reason.trim()
        ? item.reason.trim()
        : "AI did not provide a reason.",
    })).filter((item) => item.submissionId);
  } catch {
    return originals.map((entry) => ({
      submissionId: (entry.id as string) ?? "",
      recommendation: "needs_review" as const,
      score: 50,
      reason: "AI response not parseable.",
    }));
  }
}

function chunkArray<T>(items: T[], size: number) {
  const chunks: T[][] = [];
  for (let i = 0; i < items.length; i += size) {
    chunks.push(items.slice(i, i + size));
  }
  return chunks;
}

function normalizeRecommendation(value: unknown): ReviewResult["recommendation"] {
  if (value === "approve" || value === "reject" || value === "needs_review") {
    return value;
  }
  return "needs_review";
}

function clampScore(value: unknown) {
  const score = Number(value);
  if (!Number.isFinite(score)) return 50;
  return Math.max(0, Math.min(100, Math.round(score)));
}
