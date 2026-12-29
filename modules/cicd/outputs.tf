output "connection_arn" { value = aws_codestarconnections_connection.github.arn }
output "connection_status" { value = aws_codestarconnections_connection.github.connection_status }
output "pipeline_name" { value = aws_codepipeline.this.name }
output "artifact_bucket" { value = aws_s3_bucket.artifacts.bucket }
output "codedeploy_app" { value = aws_codedeploy_app.this.name }
