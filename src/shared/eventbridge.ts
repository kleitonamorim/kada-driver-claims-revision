import { PutEventsCommand } from "@aws-sdk/client-eventbridge";
import { eb, mustEnv } from "./aws.js";

export async function publish(detailType: string, detail: unknown) {
  const busName = mustEnv("EVENT_BUS_NAME");
  const source = mustEnv("EVENT_SOURCE");

  const res = await eb.send(new PutEventsCommand({
    Entries: [{
      EventBusName: busName,
      Source: source,
      DetailType: detailType,
      Detail: JSON.stringify(detail),
      Time: new Date()
    }]
  }));

  if (res.FailedEntryCount && res.FailedEntryCount > 0) {
    throw new Error(`EventBridge failed: ${JSON.stringify(res.Entries)}`);
  }
}
