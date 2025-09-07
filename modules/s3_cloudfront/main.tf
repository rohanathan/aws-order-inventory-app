

# ----------------------------
# S3 Bucket for Static Website
# ----------------------------
resource "aws_s3_bucket" "frontend" {
  bucket = var.frontend_bucket_name
}

# Enable static website hosting
resource "aws_s3_bucket_website_configuration" "frontend" {
  bucket = aws_s3_bucket.frontend.id

  index_document {
    suffix = "index.html"
  }

  error_document {
    key = "index.html"
  }
}

# Block public ACLs/policies, we’ll use CloudFront OAI instead
resource "aws_s3_bucket_public_access_block" "frontend" {
  bucket                  = aws_s3_bucket.frontend.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# ----------------------------
# CloudFront Distribution
# ----------------------------

# Origin Access Identity (OAI) for CloudFront to read from S3
resource "aws_cloudfront_origin_access_identity" "frontend" {
  comment = "OAI for frontend S3 bucket"
}

# S3 bucket policy to allow CloudFront OAI
resource "aws_s3_bucket_policy" "frontend" {
  bucket = aws_s3_bucket.frontend.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowCloudFrontAccess"
        Effect    = "Allow"
        Principal = {
          AWS = aws_cloudfront_origin_access_identity.frontend.iam_arn
        }
        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.frontend.arn}/*"
      }
    ]
  })
}

# CloudFront distribution
resource "aws_cloudfront_distribution" "frontend" {
  # --- S3 origin (static frontend) ---
  origin {
    domain_name = aws_s3_bucket.frontend.bucket_regional_domain_name
    origin_id   = "s3-frontend-origin"

    s3_origin_config {
      origin_access_identity = aws_cloudfront_origin_access_identity.frontend.cloudfront_access_identity_path
    }
  }

  # --- New ALB origin ---
  origin {
    domain_name = var.alb_dns_name
    origin_id   = "alb-backend-origin"

    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "http-only"  # ALB can be plain HTTP inside AWS
      origin_ssl_protocols   = ["TLSv1.2"]
    }
  }

  enabled             = true
  default_root_object = "index.html"

  # --- Default behavior: frontend (S3) ---
  default_cache_behavior {
    allowed_methods  = ["GET", "HEAD"]
    cached_methods   = ["GET", "HEAD"]
    target_origin_id = "s3-frontend-origin"

    forwarded_values {
      query_string = false
      cookies {
        forward = "none"
      }
    }

    viewer_protocol_policy = "redirect-to-https"
    min_ttl                = 0
    default_ttl            = 3600
    max_ttl                = 86400
  }

  # --- New behavior: API traffic to ALB ---
  ordered_cache_behavior {
    path_pattern           = "api/*"
    target_origin_id       = "alb-backend-origin"
    viewer_protocol_policy = "redirect-to-https"

    allowed_methods  = ["GET", "HEAD", "OPTIONS", "PUT", "POST", "PATCH", "DELETE"]
    cached_methods   = ["GET", "HEAD"]

    forwarded_values {
      query_string = true
      headers      = ["*"]
      cookies {
        forward = "all"
      }
    }

    min_ttl     = 0
    default_ttl = 0
    max_ttl     = 0

    # Strip the leading /api before forwarding to ALB
    function_association {
      event_type   = "viewer-request"
      function_arn = aws_cloudfront_function.strip_api_prefix.arn
    }
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }
}

# CloudFront Function to strip /api prefix from the request URI
resource "aws_cloudfront_function" "strip_api_prefix" {
  name    = "${var.frontend_bucket_name}-strip-api"
  runtime = "cloudfront-js-1.0"
  comment = "Strip /api prefix before forwarding to ALB"
  publish = true

  code = <<EOF
function handler(event) {
  var request = event.request;
  if (request.uri === '/api') {
    request.uri = '/';
  } else if (request.uri && request.uri.startsWith('/api/')) {
    request.uri = request.uri.replace(/^\/api/, '');
  }
  return request;
}
EOF
}
