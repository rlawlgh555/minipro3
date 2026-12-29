variable "project" { type = string }
variable "region" { type = string }
variable "instance_type" { type = string }
variable "private_subnet_ids" { type = list(string) }
variable "web_sg_id" { type = string }
variable "target_group_arn" { type = string }
variable "min_size" { type = number }
variable "desired_capacity" { type = number }
variable "max_size" { type = number }
variable "db_enabled" { type = bool }
variable "db_host" { type = string }
variable "db_name" { type = string }
variable "db_username" { type = string }
variable "db_password" {
  type      = string
  sensitive = true
}
