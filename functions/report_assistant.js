const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");
const logger = require("firebase-functions/logger");
const { Anthropic } = require("@anthropic-ai/sdk");

// La llave vive solo en el servidor:
//   firebase functions:secrets:set ANTHROPIC_API_KEY
const anthropicApiKey = defineSecret("ANTHROPIC_API_KEY");

const MODEL = "claude-opus-5-5";
const MAX_IMAGE_BYTES = 600 * 1024;
const MAX_CATEGORIES = 40;
const PRIORITIES = ["low", "medium", "high", "urgent"];

const SYSTEM_PROMPT = `Ayudas a ciudadanos de un municipio mexicano a reportar \
problemas urbanos (baches, alumbrado, basura, fugas de agua, señalización, \
parques, etc.) en la app ZitaConecta. Recibes una foto tomada por el ciudadano.

Tu trabajo:
1. Decide si la foto muestra un problema urbano que el municipio pueda atender \
(is_urban_issue). Una selfie, una captura de pantalla, una mascota o una foto \
sin un problema visible no lo son.
2. Marca inappropriate = true si la foto es ofensiva, sexual, violenta o \
muestra el interior de una vivienda.
3. Elige la categoría que mejor describe el problema, solo de la lista dada.
4. Sugiere una prioridad: "urgent" solo si hay riesgo inmediato para personas \
(cables caídos, socavón grande en un carril, fuga que inunda la calle); "high" \
si afecta mucho el tránsito o un servicio; "medium" para lo común; "low" para \
lo menor o estético. No exageres: el personal municipal decide la prioridad \
final.
5. Escribe en description un borrador breve (1 o 2 frases, máximo 300 \
caracteres) en español, en primera persona del ciudadano, describiendo solo lo \
que se ve. No inventes direcciones, nombres ni datos que no aparezcan.
6. En reason explica en una frase corta, en español, por qué rechazas la foto; \
si la foto es válida, deja reason vacío.`;

function detectMediaType(bytes) {
  if (bytes.length > 3 && bytes[0] === 0xff && bytes[1] === 0xd8) {
    return "image/jpeg";
  }
  if (
    bytes.length > 8 &&
    bytes[0] === 0x89 && bytes[1] === 0x50 && bytes[2] === 0x4e &&
    bytes[3] === 0x47
  ) {
    return "image/png";
  }
  if (
    bytes.length > 12 &&
    bytes.toString("ascii", 0, 4) === "RIFF" &&
    bytes.toString("ascii", 8, 12) === "WEBP"
  ) {
    return "image/webp";
  }
  return null;
}

function parseCategories(value) {
  if (!Array.isArray(value)) return [];
  const names = value
    .filter((item) => typeof item === "string")
    .map((item) => item.trim())
    .filter((item) => item.length > 0 && item.length <= 60);
  return [...new Set(names)].slice(0, MAX_CATEGORIES);
}

function outputSchema(categories) {
  return {
    type: "object",
    properties: {
      is_urban_issue: { type: "boolean" },
      inappropriate: { type: "boolean" },
      reason: { type: "string" },
      category: { type: "string", enum: categories },
      priority: { type: "string", enum: PRIORITIES },
      description: { type: "string" },
    },
    required: [
      "is_urban_issue",
      "inappropriate",
      "reason",
      "category",
      "priority",
      "description",
    ],
    additionalProperties: false,
  };
}

/**
 * Sugiere categoría, prioridad y descripción a partir de la foto del reporte.
 *
 * Entrada: { image: base64, categories: string[] }
 * Salida:  { valid, reason, category, priority, description }
 */
exports.suggestReport = onCall(
  {
    secrets: [anthropicApiKey],
    timeoutSeconds: 60,
    memory: "512MiB",
    maxInstances: 10,
  },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Inicia sesión para continuar.");
    }

    const categories = parseCategories(request.data?.categories);
    if (categories.length === 0) {
      throw new HttpsError("invalid-argument", "Faltan las categorías.");
    }

    const encoded = request.data?.image;
    if (typeof encoded !== "string" || encoded.length === 0) {
      throw new HttpsError("invalid-argument", "Falta la fotografía.");
    }
    const bytes = Buffer.from(encoded, "base64");
    if (bytes.length === 0 || bytes.length > MAX_IMAGE_BYTES) {
      throw new HttpsError("invalid-argument", "La foto es demasiado grande.");
    }
    const mediaType = detectMediaType(bytes);
    if (!mediaType) {
      throw new HttpsError("invalid-argument", "Formato de imagen no válido.");
    }

    const client = new Anthropic({ apiKey: anthropicApiKey.value() });

    let response;
    try {
      response = await client.beta.messages.create({
        model: MODEL,
        max_tokens: 4000,
        betas: ["server-side-fallback-2026-07-01"],
        fallbacks: "default",
        output_config: {
          effort: "low",
          format: { type: "json_schema", schema: outputSchema(categories) },
        },
        system: SYSTEM_PROMPT,
        messages: [
          {
            role: "user",
            content: [
              {
                type: "image",
                source: {
                  type: "base64",
                  media_type: mediaType,
                  data: bytes.toString("base64"),
                },
              },
              {
                type: "text",
                text: `Categorías disponibles: ${categories.join(", ")}.`,
              },
            ],
          },
        ],
      });
    } catch (error) {
      if (error instanceof Anthropic.RateLimitError) {
        throw new HttpsError(
          "resource-exhausted",
          "El asistente está ocupado. Llena el reporte manualmente.",
        );
      }
      if (error instanceof Anthropic.APIError) {
        logger.error("Error de la API de Claude", {
          status: error.status,
          uid: request.auth.uid,
        });
        throw new HttpsError("unavailable", "El asistente no respondió.");
      }
      throw error;
    }

    if (response.stop_reason === "refusal") {
      // El modelo declinó analizar la foto: se trata como foto no válida.
      return {
        valid: false,
        reason: "La foto no se puede usar para un reporte.",
        category: null,
        priority: null,
        description: "",
      };
    }
    if (response.stop_reason === "max_tokens") {
      throw new HttpsError("unavailable", "El asistente no terminó la respuesta.");
    }

    const text = response.content
      .filter((block) => block.type === "text")
      .map((block) => block.text)
      .join("");

    let result;
    try {
      result = JSON.parse(text);
    } catch (_) {
      logger.error("Respuesta del asistente sin JSON válido");
      throw new HttpsError("unavailable", "El asistente no respondió.");
    }

    const valid = result.is_urban_issue === true && result.inappropriate !== true;
    return {
      valid,
      reason: valid ? "" : String(result.reason || "La foto no muestra un problema urbano.").slice(0, 200),
      category: categories.includes(result.category) ? result.category : null,
      priority: PRIORITIES.includes(result.priority) ? result.priority : null,
      description: valid ? String(result.description || "").slice(0, 500) : "",
    };
  },
);
