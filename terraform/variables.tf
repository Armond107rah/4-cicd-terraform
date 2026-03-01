variable vpc_cidr_block {
  default = "10.0.0.0/16"
}
variable subnet_cidr_block {
  default = "10.0.10.0/24"
}
variable avail_zone {
  default = "us-east-1a"
}
variable env_prefix {
  default = "dev"
}
variable my_ip {
  default = "108.21.180.83/32"
  //I(wendell) added new ip address on Sunday2/15 replacing Nana's 85.246.32.98/32 from video
}
variable jenkins_ip {
  default = "159.203.96.230/32"
}
variable instance_type {
  default = "t2.micro"
}
variable region {
  default = "us-east-1"
}
