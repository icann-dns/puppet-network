# @summary Generates network interface configuration
# @param iface The name of the network interface
# @param config The network interface configuration
# @param file_prefix The prefix for the configuration file name (default: '50-static')
# @return A hash containing the interface and profile configuration
function network::interface_config (
  String $iface,
  Network::Interface $config,
  String $file_prefix = '50-static',
) >> Hash {
  $file_name = "${file_prefix}-${iface}"
  $_gatewey = [$config['gw4'], $config['gw6']].filter |$v| { $v =~ NotUndef }
  $_addresses = (Array($config['addr4'], true) + Array($config['addr6'], true)).filter |$v| { $v =~ NotUndef }
  $_nameservers = [$config['nameservers'], $config['nameservers6']].flatten.filter |$v| { $v =~ NotUndef }
  $_link_local_addressing = $config['link_local_addressing'] ? {
    Boolean => { 'LinkLocalAddressing' => $config['link_local_addressing'].bool2str('yes', 'no') },
    Enum => { 'LinkLocalAddressing' => $config['link_local_addressing'] },
    default => {},
  }
  $_vlans = $config['vlans'] ? {
    Undef   => [],
    # TODO: this can go back to integer once PR is merged
    default => $config['vlans'].keys().map |$vlan_id| { "${iface}.${vlan_id}" },
  }
  # The systemd::networkd::interface will gracefully handle empty values
  $_profile = {
    'Network' => {
      'Gateway' => $_gatewey,
    },
  }
  $_interface = {
    'filename' => $file_name,
    'network' => {
      'Match' => {
        'Name' => $iface,
      },
      'Network' => {
        'Address'             => $_addresses,
        'DNS'                 => $_nameservers,
        'VLAN'                => $_vlans,
        'IPv6AcceptRA'        => 'no',
      } + $_link_local_addressing,
    },
  }
  $_config = {
    'interface' => $_interface,
    'profile'   => $_profile,
  }
  return $_config
}
