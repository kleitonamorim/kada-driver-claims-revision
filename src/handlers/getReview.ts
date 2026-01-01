import type { APIGatewayProxyEventV2, APIGatewayProxyResultV2 } from "aws-lambda";
import { getReview } from "../shared/ddb.js";

export const handler = async (event: APIGatewayProxyEventV2): Promise<APIGatewayProxyResultV2> => {
  try {
    const requestId = event.pathParameters?.requestId;
    if (!requestId) {
      return { statusCode: 400, headers: { "content-type": "application/json" }, body: JSON.stringify({ error: "requestId é obrigatório" }) };
    }

    const item = await getReview(requestId);
    if (!item) {
      return { statusCode: 404, headers: { "content-type": "application/json" }, body: JSON.stringify({ error: "Não encontrado" }) };
    }

    return { statusCode: 200, headers: { "content-type": "application/json" }, body: JSON.stringify(item) };
  } catch (e: any) {
    return { statusCode: 500, headers: { "content-type": "application/json" }, body: JSON.stringify({ error: e?.message ?? "Erro interno" }) };
  }
};
