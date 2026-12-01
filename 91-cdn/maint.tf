resource "aws_cloudfront_distribution" "alb" {
  enabled = true
  comment = "CloudFront distribution for ALB"

  # 1. ALB Origin Configuration
  origin {
    domain_name = "${var.project}-${var.environment}.${var.domain_name}"
    origin_id   = "${var.project}-${var.environment}.${var.domain_name}"

    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "https-only" # Or "http-only" / "match-viewer"
      origin_ssl_protocols   = ["TLSv1.2"]

    }

  }
  # Cache behavior with precedence 0
  # 0
  ordered_cache_behavior {
    path_pattern     = "/images/*"
    allowed_methods  = ["GET", "HEAD", "OPTIONS"]
    cached_methods   = ["GET", "HEAD", "OPTIONS"]
    target_origin_id = "${var.project}-${var.environment}.${var.domain_name}"


    min_ttl                = 0
    default_ttl            = 86400
    max_ttl                = 31536000
    compress               = true
    cache_policy_id        = data.aws_cloudfront_cache_policy.caching_optimised.id
    viewer_protocol_policy = "redirect-to-https"
  }

  # 1
  ordered_cache_behavior {
    path_pattern     = "/video/*"
    allowed_methods  = ["GET", "HEAD", "OPTIONS"]
    cached_methods   = ["GET", "HEAD", "OPTIONS"]
    target_origin_id = "${var.project}-${var.environment}.${var.domain_name}"


    min_ttl                = 0
    default_ttl            = 86400
    max_ttl                = 31536000
    compress               = true
    cache_policy_id        = data.aws_cloudfront_cache_policy.caching_optimised.id
    viewer_protocol_policy = "redirect-to-https"
  }
  # Default Cache Behavior (Configured for Dynamic ALB Traffic)

  default_cache_behavior {
    target_origin_id       = "${var.project}-${var.environment}.${var.domain_name}"
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["GET", "HEAD", "OPTIONS", "PUT", "POST", "PATCH", "DELETE"]
    cached_methods         = ["GET", "HEAD", "OPTIONS"]
    compress               = true

    # Forward query strings, cookies, and headers required by apps to the ALB
    cache_policy_id = data.aws_cloudfront_cache_policy.caching_disabled.id

  }

  # 3. Restrictions & Viewer Certificate
  restrictions {
    geo_restriction {
      restriction_type = "whitelist"
      locations        = ["US", "IN", "GB", "DE"]
    }
  }

  viewer_certificate {
    # Alternatively, specify your ACM certificate ARN for custom domains:
    acm_certificate_arn      = data.aws_ssm_parameter.certificate_arn.value
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }


}

resource "aws_route53_record" "cdn" {
  zone_id = var.zone_id
  name    = "${var.project}-cdn.${var.domain_name}" #roboshop-cdn.dewsecopai.online
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.alb.domain_name
    zone_id                = aws_cloudfront_distribution.alb.hosted_zone_id
    evaluate_target_health = true
  }
  allow_overwrite = true
}
