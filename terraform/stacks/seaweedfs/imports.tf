import {
  for_each = local.public_read_buckets

  to = aws_s3_bucket_policy.public_read[each.key]
  id = each.key
}

import {
  for_each = local.cors_buckets

  to = aws_s3_bucket_cors_configuration.this[each.key]
  id = each.key
}
