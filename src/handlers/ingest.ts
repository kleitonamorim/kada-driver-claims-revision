import type { APIGatewayProxyEventV2, APIGatewayProxyResultV2 } from "aws-lambda";
import { randomUUID } from "crypto";
import { StartExecutionCommand } from "@aws-sdk/client-sfn";
import { sfn, mustEnv } from "../shared/aws.js";
import { putReview } from "../shared/ddb.js";
import { CreateReviewRequestSchema } from "../shared/schemas.js";

export const handler = async (event: APIGatewayProxyEventV2): Promise<APIGatewayProxyResultV2> => {
  try {
    const body = event.body ? JSON.parse(event.body) : {};
    const input = CreateReviewRequestSchema.parse(body);

    const requestId = `REQ_${randomUUID()}`;
    const createdAt = new Date().toISOString();

    await putReview({
      requestId,
      createdAt,
      status: "RECEIVED",
      empresa: input.empresa,
      cpf: input.cpf,
      caso: input.caso,
      processo: input.processo ?? null,
      pnr: input.pnr ?? null
    });

    const stateMachineArn = mustEnv("STATE_MACHINE_ARN");

    await sfn.send(new StartExecutionCommand({
      stateMachineArn,
      name: requestId,
      input: JSON.stringify({
        requestId,
        createdAt,
        input
      })
    }));

    return {
      statusCode: 202,
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ requestId, status: "RECEIVED" })
    };
  } catch (e: any) {
    return {
      statusCode: 400,
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ error: e?.message ?? "Bad Request" })
    };
  }
};
