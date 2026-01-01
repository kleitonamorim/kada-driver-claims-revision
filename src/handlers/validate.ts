import { ReviewContextSchema } from "../shared/schemas.js";
import { updateReview } from "../shared/ddb.js";

export const handler = async (event: unknown) => {
  const ctx = ReviewContextSchema.parse(event);
  const cpfDigits = ctx.input.cpf.replace(/\D/g, "");

  if (cpfDigits.length !== 11) {
    await updateReview(ctx.requestId, { status: "NEEDS_MANUAL_REVIEW", reason: "CPF inválido" });
    return { ...ctx, status: "NEEDS_MANUAL_REVIEW", reason: "CPF inválido" };
  }

  await updateReview(ctx.requestId, { status: "VALIDATED" });
  return { ...ctx, status: "VALIDATED" };
};
