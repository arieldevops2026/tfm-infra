# Security groups: cortafuegos de cada instancia.
#
# Ninguna instancia acepta conexiones desde internet. El acceso de administración se hace
# con SSM, que funciona con conexiones de SALIDA desde la instancia hacia AWS.

resource "aws_security_group" "k3s" {
  name        = "tfm-k3s"
  description = "Instancia K3s: solo recibe HTTP desde el generador de carga"
  vpc_id      = aws_vpc.lab.id
  tags        = { Name = "tfm-k3s" }
}

resource "aws_security_group" "loadgen" {
  name        = "tfm-loadgen"
  description = "Generador de carga: sin entradas"
  vpc_id      = aws_vpc.lab.id
  tags        = { Name = "tfm-loadgen" }
}

# Entrada a Traefik (puerto 80) solo desde las instancias del security group del generador
resource "aws_vpc_security_group_ingress_rule" "k3s_http_from_loadgen" {
  security_group_id            = aws_security_group.k3s.id
  referenced_security_group_id = aws_security_group.loadgen.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  description                  = "HTTP del generador de carga hacia Traefik"
}

# Salida libre: descargar K3s, Argo CD, imágenes, y hablar con SSM
resource "aws_vpc_security_group_egress_rule" "k3s_all" {
  security_group_id = aws_security_group.k3s.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
  description       = "Salida a internet"
}

resource "aws_vpc_security_group_egress_rule" "loadgen_all" {
  security_group_id = aws_security_group.loadgen.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
  description       = "Salida a internet y a la instancia K3s"
}
