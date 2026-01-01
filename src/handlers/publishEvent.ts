import { ReviewContextSchema } from "../shared/schemas.js";
import { publish } from "../shared/eventbridge.js";

export const handler = async (event: unknown) => {
  const ctx = ReviewContextSchema.parse(event);

  await publish("driver.review.completed", {
    type: "driver.review.completed",
    requestId: ctx.requestId,
    caso: ctx.input.caso,
    status: ctx.status ?? "NEEDS_MANUAL_REVIEW",
    reason: ctx.reason,
    completedAt: new Date().toISOString()
  });

  return ctx;
};
