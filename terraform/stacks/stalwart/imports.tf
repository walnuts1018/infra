import {
  to = aws_ses_domain_identity.walnuts_dev
  id = "walnuts.dev"
}

import {
  to = aws_ses_domain_dkim.walnuts_dev
  id = "walnuts.dev"
}

import {
  to = aws_ses_domain_mail_from.walnuts_dev
  id = "walnuts.dev"
}

import {
  to = aws_iam_user.stalwart_ses_smtp
  id = "stalwart-ses-smtp"
}

import {
  to = aws_iam_user_policy.stalwart_ses_smtp
  id = "stalwart-ses-smtp:ses-send-raw-email"
}

import {
  to = cloudflare_dns_record.spf_walnuts_dev
  id = "48b02398c8bc932f4d0b1dba83de196c/4a534f32d60a2508051e16684293119b"
}

import {
  to = cloudflare_dns_record.dmarc_walnuts_dev
  id = "48b02398c8bc932f4d0b1dba83de196c/5929c6721a8bdb821e7248c29556a629"
}

import {
  to = cloudflare_dns_record.amazonses_verification_record_walnuts_dev
  id = "48b02398c8bc932f4d0b1dba83de196c/e1569fe4b551aebe872f2f4999520ba4"
}

import {
  to = cloudflare_dns_record.amazonses_dkim_walnuts_dev[0]
  id = "48b02398c8bc932f4d0b1dba83de196c/9c3406c2abb172e4b412b2561faa6382"
}

import {
  to = cloudflare_dns_record.amazonses_dkim_walnuts_dev[1]
  id = "48b02398c8bc932f4d0b1dba83de196c/866cdecfdd3c374159cf051e7a986c16"
}

import {
  to = cloudflare_dns_record.amazonses_dkim_walnuts_dev[2]
  id = "48b02398c8bc932f4d0b1dba83de196c/83084e43b14c463d8d4322d3171dcbf4"
}

import {
  to = cloudflare_dns_record.amazonses_mail_from_mx_walnuts_dev
  id = "48b02398c8bc932f4d0b1dba83de196c/4ee6838de2e28ea29544231594ef7e6e"
}

import {
  to = cloudflare_dns_record.spf_mail_walnuts_dev
  id = "48b02398c8bc932f4d0b1dba83de196c/f6ad4fe4bd51133d28b3ddc0eccc2254"
}

import {
  to = cloudflare_dns_record.stalwart_a
  id = "48b02398c8bc932f4d0b1dba83de196c/3df0f5f13f2febb998a258d683c7a4ea"
}

import {
  to = cloudflare_dns_record.mx_walnuts_dev
  id = "48b02398c8bc932f4d0b1dba83de196c/076187a076e202581e9667d41b6218e2"
}

import {
  to = cloudflare_dns_record.stalwart_autoconfig
  id = "48b02398c8bc932f4d0b1dba83de196c/52745f2595c277f55924163d3083a250"
}

import {
  to = cloudflare_dns_record.stalwart_autodiscover
  id = "48b02398c8bc932f4d0b1dba83de196c/fa4d3e97804979f448ea1b7a9c63bffb"
}

import {
  to = cloudflare_dns_record.srv_imap
  id = "48b02398c8bc932f4d0b1dba83de196c/ca7bbe8c7dca5404c0d1fc5f2aa4a521"
}

import {
  to = cloudflare_dns_record.srv_imaps
  id = "48b02398c8bc932f4d0b1dba83de196c/3d2fe9f19f301f18b75037ce00ada5a6"
}

import {
  to = cloudflare_dns_record.srv_submission
  id = "48b02398c8bc932f4d0b1dba83de196c/58ffa6680b4b727e4c51365a2b36d941"
}

import {
  to = cloudflare_dns_record.srv_submissions
  id = "48b02398c8bc932f4d0b1dba83de196c/4ee21f5cb60bd9935cd9167ddc54ffc4"
}

import {
  to = cloudflare_dns_record.srv_smtps
  id = "48b02398c8bc932f4d0b1dba83de196c/01e01a93f334e02ce841185d6735a11d"
}
