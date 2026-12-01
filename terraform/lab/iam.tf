# Rol IAM de las instancias: les permite registrarse en SSM para que se pueda entrar a
# ellas sin SSH. No tiene ningún otro permiso.

resource "aws_iam_role" "ec2_ssm" {
  name = "tfm-ec2-ssm"

  # Quién puede asumir el rol: solo el servicio EC2
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

# Política gestionada por AWS con lo mínimo para el agente de SSM
resource "aws_iam_role_policy_attachment" "ssm_core" {
  role       = aws_iam_role.ec2_ssm.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# El "instance profile" es el envoltorio con el que una EC2 recibe un rol
resource "aws_iam_instance_profile" "ec2_ssm" {
  name = "tfm-ec2-ssm"
  role = aws_iam_role.ec2_ssm.name
}
