
# Get the private route tables created by the VPC module
# Associate private subnet 1 with the NAT Gateway route table

resource "aws_route" "private_nat_gateway" {
  count = length(module.vpc.private_route_table_ids)

  route_table_id         = module.vpc.private_route_table_ids[count.index]
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = module.vpc.natgw_ids[0]

  depends_on = [
    module.vpc
  ]
}
