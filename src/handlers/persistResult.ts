import { ReviewContextSchema } from "../shared/schemas.js";
import { updateReview } from "../shared/ddb.js";

export const handler = async (event: unknown) => {
  const ctx = ReviewContextSchema.parse(event);
  await updateReview(ctx.requestId, {
    status: ctx.status ?? "NEEDS_MANUAL_REVIEW",
    reason: ctx.reason ?? null,
    completedAt: new Date().toISOString()
  });
  return ctx;
};
