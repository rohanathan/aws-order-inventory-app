import boto3, json, os

sns = boto3.client("sns")

def lambda_handler(event, context):
    for record in event["Records"]:
        msg = json.loads(record["body"])
        sku = msg.get("sku")
        stock = msg.get("stock")

        sns.publish(
            TopicArn=os.environ["SNS_TOPIC_ARN"],
            Subject=f"Low Stock Alert: {sku}",
            Message=f"Item {sku} is running low. Remaining stock: {stock}"
        )

    return {"status": "alerts sent"}
