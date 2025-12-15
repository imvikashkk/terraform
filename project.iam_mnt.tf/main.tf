terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.14.1"
    }
  }
}


provider "aws" {
  region = "ap-south-2"
}


locals {
  user_data = yamldecode(file("./users.yml")).users
  user_policy_pair_list = flatten([for user in local.user_data : [for pl in user.access_policies : {
    username = user.username
    policy   = pl
  }]])
  user_policy_pair_map = {
    for index, pair in local.user_policy_pair_list :
    "${pair.username}-${index}" => pair
  }
}


resource "aws_iam_user" "users" {
  for_each = toset(local.user_data[*].username)
  name     = each.value
}


resource "aws_iam_user_login_profile" "pr" {
  for_each                = aws_iam_user.users
  user                    = each.value.name
  password_length         = 12
  password_reset_required = false

  lifecycle {
    ignore_changes = [
      password_length,
      password_reset_required,
      pgp_key
    ]
  }
}


resource "aws_iam_user_policy_attachment" "upa" {
  for_each   = local.user_policy_pair_map
  user       = aws_iam_user.users[each.value.username].name
  policy_arn = "arn:aws:iam::aws:policy/${each.value.policy}"
}
