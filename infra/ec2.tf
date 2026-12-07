resource "aws_instance" "app_server" {
  count         = 2
  ami           = "ami-0c55b159cbfafe1f0"
  instance_type = "t3.micro"

  tags = {
    Name        = "ministack-app-${count.index + 1}"
    Environment = "local"
  }
}
