import type { AnalyzedGraffiti, ExtractedTagInstance } from "../types.js";

const OPENAI_ENDPOINT = "https://api.openai.com/v1/chat/completions";

interface OpenAIResponse {
  choices?: Array<{
    message?: {
      content?: string;
    };
  }>;
}

function sanitizeInstances(instances: unknown): ExtractedTagInstance[] {
  if (!Array.isArray(instances)) {
    return [];
  }

  return instances
    .map((instance) => {
      if (!instance || typeof instance !== "object") {
        return null;
      }

      const value = instance as Record<string, unknown>;
      const extractedText = typeof value.extracted_text === "string" ? value.extracted_text : null;
      const confidenceRaw = value.confidence_text;
      const confidence =
        typeof confidenceRaw === "number"
          ? Math.min(1, Math.max(0, confidenceRaw))
          : typeof confidenceRaw === "string"
            ? Math.min(1, Math.max(0, Number(confidenceRaw) || 0))
            : 0;

      return {
        extractedText,
        confidence
      };
    })
    .filter((entry): entry is ExtractedTagInstance => entry !== null);
}

function fakeAI(imageUrl: string): AnalyzedGraffiti {
  const path = imageUrl.toLowerCase();
  if (path.includes("no-graffiti") || path.includes("no_graffiti")) {
    return {
      graffitiDetected: false,
      instances: [],
      rawModelMetadata: { provider: "fake" }
    };
  }

  if (path.includes("multi")) {
    return {
      graffitiDetected: true,
      instances: [
        { extractedText: "AXLE", confidence: 0.94 },
        { extractedText: null, confidence: 0.2 }
      ],
      rawModelMetadata: { provider: "fake" }
    };
  }

  if (path.includes("readable-axle") || path.includes("readable_axle")) {
    return {
      graffitiDetected: true,
      instances: [{ extractedText: "AXLE", confidence: 0.96 }],
      rawModelMetadata: { provider: "fake" }
    };
  }

  return {
    graffitiDetected: true,
    instances: [{ extractedText: "UNREADABLE", confidence: 0.9 }],
    rawModelMetadata: { provider: "fake" }
  };
}

export async function analyzeGraffitiImage(params: {
  imageUrl: string;
  submissionId: string;
}): Promise<AnalyzedGraffiti> {
  if (process.env.USE_FAKE_AI === "true") {
    return fakeAI(params.imageUrl);
  }

  const apiKey = process.env.OPENAI_API_KEY;
  if (!apiKey) {
    throw new Error("OPENAI_API_KEY is not configured");
  }

  const model = process.env.OPENAI_MODEL ?? "gpt-4o-mini";

  const body = {
    model,
    response_format: { type: "json_object" },
    messages: [
      {
        role: "system",
        content:
          "You detect graffiti in images and return strict JSON with graffiti_detected:boolean and instances:[{extracted_text:string|null,confidence_text:number}]"
      },
      {
        role: "user",
        content: [
          {
            type: "text",
            text: "Analyze this image for graffiti tags. If unreadable, set extracted_text to null. Return only JSON."
          },
          {
            type: "image_url",
            image_url: {
              url: params.imageUrl
            }
          }
        ]
      }
    ],
    temperature: 0
  };

  const response = await fetch(OPENAI_ENDPOINT, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${apiKey}`
    },
    body: JSON.stringify(body)
  });

  if (!response.ok) {
    const payload = await response.text();
    throw new Error(`OpenAI request failed (${response.status}): ${payload}`);
  }

  const payload = (await response.json()) as OpenAIResponse;
  const content = payload.choices?.[0]?.message?.content;

  if (!content) {
    throw new Error("OpenAI response did not include content");
  }

  let parsed: Record<string, unknown>;
  try {
    parsed = JSON.parse(content) as Record<string, unknown>;
  } catch (error) {
    throw new Error(`OpenAI content is not valid JSON: ${String(error)}`);
  }

  const graffitiDetected = Boolean(parsed.graffiti_detected);
  const instances = sanitizeInstances(parsed.instances);

  return {
    graffitiDetected,
    instances,
    rawModelMetadata: {
      provider: "openai",
      model,
      submission_id: params.submissionId
    }
  };
}
