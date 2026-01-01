import { PutCommand, UpdateCommand, GetCommand } from "@aws-sdk/lib-dynamodb";
import { ddb, mustEnv } from "./aws.js";

const TABLE = () => mustEnv("DDB_TABLE_NAME");

export async function putReview(item: any) {
  await ddb.send(new PutCommand({ TableName: TABLE(), Item: item }));
}

export async function updateReview(requestId: string, patch: Record<string, any>) {
  // simple SET expression
  const keys = Object.keys(patch);
  const exprParts = keys.map((k, i) => `#k${i} = :v${i}`);
  const ExpressionAttributeNames: Record<string,string> = {};
  const ExpressionAttributeValues: Record<string, any> = {};
  keys.forEach((k,i)=>{ ExpressionAttributeNames[`#k${i}`]=k; ExpressionAttributeValues[`:v${i}`]=patch[k]; });

  await ddb.send(new UpdateCommand({
    TableName: TABLE(),
    Key: { requestId },
    UpdateExpression: "SET " + exprParts.join(", "),
    ExpressionAttributeNames,
    ExpressionAttributeValues
  }));
}

export async function getReview(requestId: string) {
  const res = await ddb.send(new GetCommand({ TableName: TABLE(), Key: { requestId }}));
  return res.Item;
}
