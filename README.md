terraform apply -var="key_pair_name=handson-key" -var="your_ip_cidr=$(curl -4 -s ifconfig.me)/32" -var="use_rhel=true" -var="use_detailed_monitoring=true"
