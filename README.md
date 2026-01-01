# Kada Serverless Prototype (AWS)
Protótipo funcional **serverless completo** com:
- **API Gateway (HTTP API) + Lambda** para receber solicitações HTTP reais
- **Step Functions** para orquestrar estados de revisão
- **DynamoDB** para persistência de status
- **EventBridge** como barramento de eventos
- **SQS (+ DLQ)** para processamento assíncrono/integrações
- **CloudWatch Dashboard + Alarms** provisionados via Terraform

> Segurança: este repositório inclui apenas `.env.example` com **placeholders**. **Nunca** comite credenciais reais.

## Arquitetura (fluxo)
1. Cliente chama `POST /reviews` (API Gateway).
2. `ingest` Lambda cria o registro (DynamoDB) e inicia a execução do Step Functions.
3. Step Functions orquestra:
   - Validate (Lambda)
   - Evaluate (Lambda)
   - PersistResult (Lambda)
   - PublishEvent (Lambda -> EventBridge)
4. EventBridge roteia eventos para SQS (notify queue). Um worker Lambda pode consumir se desejar (opcional).

## Requisitos
- Node.js 20+
- Terraform 1.5+
- AWS CLI configurada (SSO/Role recomendado)

## Deploy (Terraform)
```bash
cd infra
terraform init
terraform apply
```

Após o apply, use os outputs:
- `api_url`
- `event_bus_name`
- `dynamodb_table_name`

## Build local (opcional)
Terraform usa `archive_file` para empacotar os Lambdas a partir de `dist/`.
Para gerar `dist/`:
```bash
npm i
npm run build
```

## Teste rápido (após deploy)
```bash
curl -X POST "$API_URL/reviews" \
  -H "content-type: application/json" \
  -d '{"empresa":1,"cpf":"123.456.798-00","caso":10,"processo":"0000000-00.2015.0.00.0000","pnr":"ATEST1"}'
```

## Estrutura
- `src/handlers/*` Lambdas (TypeScript)
- `src/shared/*` schemas e helpers
- `infra/*` Terraform (API GW, Lambda, SFN, DDB, EventBridge, SQS, CloudWatch)


## Endpoint adicional
- `GET /reviews/{requestId}`: consulta status no DynamoDB

## Notificações (SNS)
Alarmes do CloudWatch publicam em um tópico SNS para notificação real (email/ChatOps). Configure uma subscription após o deploy.

## Logs Insights
O Terraform cria `query definitions` (CloudWatch Logs Insights) para acelerar troubleshooting.
