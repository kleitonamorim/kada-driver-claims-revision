import type { SQSEvent } from "aws-lambda";

export const handler = async (event: SQSEvent) => {
  for (const rec of event.Records) {
    const payload = JSON.parse(rec.body);
    console.log("[NOTIFY]", payload);
  }
  return {};
};
