import { z } from "zod";

export const CreateReviewRequestSchema = z.object({
  empresa: z.number(),
  cpf: z.string(),
  caso: z.number(),
  processo: z.string().optional(),
  pnr: z.string().optional()
});
export type CreateReviewRequest = z.infer<typeof CreateReviewRequestSchema>;

export const ReviewContextSchema = z.object({
  requestId: z.string(),
  createdAt: z.string(),
  input: CreateReviewRequestSchema,
  // status fields
  status: z.enum(["RECEIVED","VALIDATED","APPROVED","REJECTED","NEEDS_MANUAL_REVIEW"]).optional(),
  reason: z.string().optional()
});
export type ReviewContext = z.infer<typeof ReviewContextSchema>;
