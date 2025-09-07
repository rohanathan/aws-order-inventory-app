import boto3, json, os, logging, traceback
from reportlab.lib.pagesizes import letter
from reportlab.pdfgen import canvas

s3 = boto3.client("s3")
ses = boto3.client("ses")

def lambda_handler(event, context):
    logging.getLogger().setLevel(logging.INFO)
    logging.info("invoice lambda invoked with %d record(s)", len(event.get("Records", [])))

    for record in event["Records"]:
        try:
            order = json.loads(record["body"])
        except Exception as e:
            logging.error("failed to parse SQS body: %s", e)
            logging.info("raw body: %s", record.get("body"))
            raise

        order_id = order["orderId"]
        sku = order["sku"]
        qty = order["quantity"]
        email = order["customerEmail"]
        bucket = os.environ["INVOICE_BUCKET"]

        try:
            # Generate PDF in /tmp
            pdf_path = f"/tmp/{order_id}.pdf"
            c = canvas.Canvas(pdf_path, pagesize=letter)
            c.drawString(100, 750, "Invoice")
            c.drawString(100, 730, f"Order ID: {order_id}")
            c.drawString(100, 710, f"Product: {sku}")
            c.drawString(100, 690, f"Quantity: {qty}")
            c.save()

            # Upload to S3
            key = f"invoices/{order_id}.pdf"
            s3.upload_file(pdf_path, bucket, key)
            logging.info("uploaded PDF to s3://%s/%s", bucket, key)

            # Generate a presigned S3 link (valid for 24 hours)
            s3_link = s3.generate_presigned_url(
                ClientMethod="get_object",
                Params={"Bucket": bucket, "Key": key},
                ExpiresIn=86400,
            )

            # Send SES email
            ses.send_email(
                Source=os.environ["INVOICE_SENDER_EMAIL"],   # must be SES-verified
                Destination={"ToAddresses": [email]},
                Message={
                    "Subject": {"Data": f"Invoice {order_id}"},
                    "Body": {"Html": {"Data": f"<h1>Your Invoice</h1><p>Download here: <a href='{s3_link}'>Invoice file</a></p>"}}
                }
            )
            logging.info("sent SES email to %s for order %s", email, order_id)
        except Exception as e:
            logging.error("processing failed for order %s: %s", order_id, e)
            logging.error(traceback.format_exc())
            raise

    return {"status": "invoices sent"}
