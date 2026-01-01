import { DynamoDBClient } from "@aws-sdk/client-dynamodb";
import { DynamoDBDocumentClient } from "@aws-sdk/lib-dynamodb";
import { EventBridgeClient } from "@aws-sdk/client-eventbridge";
import { SFNClient } from "@aws-sdk/client-sfn";

const region = process.env.AWS_REGION || "us-east-1";

export const ddb = DynamoDBDocumentClient.from(new DynamoDBClient({ region }));
export const eb = new EventBridgeClient({ region });
export const sfn = new SFNClient({ region });

export function mustEnv(name: string): string {
  const v = process.env[name];
  if (!v) throw new Error(`Missing env var: ${name}`);
  return v;
}
