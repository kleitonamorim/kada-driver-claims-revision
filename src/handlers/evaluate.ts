import { ReviewContextSchema } from "../shared/schemas.js";

export const handler = async (event: unknown) => {
  const ctx = ReviewContextSchema.parse(event);

  // Protótipo: regra simples para simular decisão
  // casos pares -> APPROVED, ímpares -> NEEDS_MANUAL_REVIEW
  if (ctx.input.caso % 2 === 0) {
    return { ...ctx, status: "APPROVED" as const };
  }
  return { ...ctx, status: "NEEDS_MANUAL_REVIEW" as const, reason: "Regra protótipo: caso ímpar" };
};
