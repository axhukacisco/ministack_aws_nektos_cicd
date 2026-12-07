resource "aws_security_group" "vm" {
  name        = "${local.name_prefix}-vm-sg"
  description = "Security group for the ${var.env} EC2 instance."
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "SSH from the configured trusted CIDR."
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_ingress_cidr]
  }

  egress {
    description = "Allow outbound IPv4 traffic."
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-vm-sg"
  })
}
