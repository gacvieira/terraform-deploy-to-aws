resource "aws_s3_bucket" "meu_bucket" {
  bucket = "terraform-state-gacvieira"

  tags = {
    Name        = "Primeiro-Bucket"
    Environment = "Teste"
  }
}

resource "aws_s3_bucket_versioning" "meu_bucket" {
  bucket = aws_s3_bucket.meu_bucket.id

  versioning_configuration {
    status = "Enabled"
  }
}
