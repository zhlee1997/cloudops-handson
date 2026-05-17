resource "aws_iam_role" "cloudops_lab_role" {
  name = "cloudops-lab-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Service = "ec2.amazonaws.com"
        }

        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name = "cloudops-lab-role"
  }
}

resource "aws_iam_policy" "ssm_parameter_access" {
  name        = "cloudops-lab-ssm-parameter-access"
  description = "Allow EC2 to manage SSM parameters for CloudWatch Agent"

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Action = [
          "ssm:PutParameter",
          "ssm:GetParameter",
          "ssm:DeleteParameter"
        ]

        # allow all resources
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "ssm_core" {
  role       = aws_iam_role.cloudops_lab_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy_attachment" "cloudwatch_agent" {
  role       = aws_iam_role.cloudops_lab_role.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

resource "aws_iam_role_policy_attachment" "ssm_parameter_access_attach" {
  role       = aws_iam_role.cloudops_lab_role.name
  policy_arn = aws_iam_policy.ssm_parameter_access.arn
}
