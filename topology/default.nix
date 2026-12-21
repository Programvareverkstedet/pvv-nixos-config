{ config, pkgs, lib, values, ... }:
let
  inherit
    (config.lib.topology)
    mkInternet
    mkRouter
    mkSwitch
    mkDevice
    mkConnection;
in {
  imports = [
    ./non-nixos-machines.nix
  ];

  ### Networks

  networks.pvv = {
    name = "PVV Network";
    cidrv4 = lib.head values.pvv.ipv4;
    cidrv6 = lib.head values.pvv.ipv6;
  };

  networks.site-vpn = {
    name = "OpenVPN Site to Site";
    style = {
      primaryColor = "#9dd68d";
      secondaryColor = null;
      pattern = "dashed";
    };
  };

  networks.ntnu = {
    name = "NTNU";
    cidrv4 = lib.head values.ntnu.ntnunet.ipv4;
    cidrv6 = lib.head values.ntnu.ntnunet.ipv6;
  };

  networks.ntnu-guest = {
    name = "NTNU guest network (gamlenettet)";
    cidrv4 = "10.53.24.0/22";
    cidrv6 = "2001:700:300:17b3::/64";
  };

  networks.kana-nat = {
    name = "kana Wi-Fi (NAT)";
    cidrv4 = "192.168.88.0/24";
  };

  nodes.internet = mkInternet {
    connections = mkConnection "ntnu" "wan1";
  };

  nodes.ntnu = mkRouter "NTNU" {
    interfaceGroups = [ ["wan1"] ["eth1" "eth2" "eth3"] ];
    connections.eth1 = mkConnection "el-swd" "wan1";
    connections.eth2 = mkConnection "kjemi-dsw" "wan1";
    connections.eth3 = mkConnection "stackit" "*";
    interfaces.eth1.network = "ntnu";
  };

  ### Brus

  nodes.el-swd = mkRouter "el-swd (NTNU, Elektro)" {
    interfaceGroups = [ ["wan1"] ["eth1"] ];
    connections.eth1 = mkConnection "el-326-sw" "uplink";
    interfaces.eth1.network = "pvv";
  };

  nodes.el-326-sw = mkSwitch "el-326-sw (NTNU)" {
    interfaceGroups = [ [ "uplink" "A6" ] ];
    connections.A6 = mkConnection "nintendo" "port19";
  };

  nodes.nintendo = mkSwitch "Nintendo (brus switch)" {
    interfaceGroups = [ (lib.genList (i: "port${toString (i + 1)}") 24) ];

    connections = {
      port1 = mkConnection "innovation" "em0";
      port2 = mkConnection "isvegg" "eno1";
      port3 = mkConnection "powerpuff-cluster" "blossom";
      port5 = mkConnection "lupine-5" "enp0s31f6";
      port8 = mkConnection "sleipner" "enp2s0";
      port9 = mkConnection "lupine-3" "enp0s31f6";
      port10 = mkConnection "buskerud" "eth1";
      port11 = mkConnection "bicep" "ens10f3";
      port13 = mkConnection "knutsen" "em0";
      port14 = mkConnection "microbel" "eth0";
      port15 = mkConnection "powerpuff-cluster" "bubbles";
      port16 = mkConnection "bekkalokk" "enp2s0";
      port20 = mkConnection "lupine-4" "enp0s31f6";
      port21 = mkConnection "lupine-1" "enp0s31f6";
      port23 = mkConnection "powerpuff-cluster" "buttercup";
      port24 = mkConnection "lupine-2" "enp0s31f6";
    };
  };

  nodes.bekkalokk.hardware.info = "Supermicro X9SCL/X9SCM";

  nodes.lupine-1.hardware.info = "Dell OptiPlex 7040";
  nodes.lupine-2.hardware.info = "Dell OptiPlex 7040";
  nodes.lupine-3.hardware.info = "Dell OptiPlex 5050";
  nodes.lupine-4.hardware.info = "Dell OptiPlex 5050";
  nodes.lupine-5.hardware.info = "Dell OptiPlex 5050";

  nodes.lupine-5.interfaces.br0.sharesNetworkWith = lib.mkForce [ (x: x == "enp0s31f6") ];
  nodes.lupine-5.interfaces.tap0 = {
    network = "site-vpn";
    virtual = true;
    icon = "${pkgs.super-tiny-icons}/share/icons/SuperTinyIcons/svg/openvpn.svg";
    sharesNetworkWith = lib.mkForce [ ];
  };

  nodes.buskerud = mkDevice "buskerud" {
    deviceIcon = ./icons/proxmox.svg;
    interfaceGroups = [ [ "eth1" ] ];

    interfaces.eth1.network = "pvv";

    services = {
      proxmox = {
        name = "Proxmox web interface";
        info = "https://buskerud.pvv.ntnu.no:8006/";
      };
    };
  };

  nodes.shark = {
    guestType = "proxmox";
    parent = config.nodes.buskerud.id;

    interfaces.ens18.network = "pvv";
  };

  ### Powerpuff

  nodes.powerpuff-cluster = mkDevice "Powerpuff Cluster" {
    deviceIcon = ./icons/proxmox.svg;

    hardware.info = "Dell PowerEdge R730 x 3";

    interfaceGroups = [ [ "blossom" "bubbles" "buttercup" ] ];

    services = {
      proxmox = {
        name = "Proxmox web interface";
        details.bubbles.text = "https://bubbles.pvv.ntnu.no:8006/";
        details.blossom.text = "https://blossom.pvv.ntnu.no:8006/";
        details.buttercup.text = "https://buttercup.pvv.ntnu.no:8006/";
      };
    };
  };

  nodes.kommode = {
    guestType = "proxmox";
    parent = config.nodes.powerpuff-cluster.id;

    interfaces.ens18.network = "pvv";
  };

  nodes.temmie = {
    guestType = "proxmox";
    parent = config.nodes.powerpuff-cluster.id;

    interfaces.ens18.network = "pvv";
  };

  nodes.wenche = {
    guestType = "proxmox";
    parent = config.nodes.powerpuff-cluster.id;

    interfaces.ens18.network = "pvv";
  };

  nodes.sam = {
    guestType = "proxmox";
    parent = config.nodes.powerpuff-cluster.id;

    interfaces.ens18.network = "pvv";
  };

  nodes.vrengern = {
    guestType = "proxmox";
    parent = config.nodes.powerpuff-cluster.id;

    interfaces.ens18.network = "pvv";
  };

  ### PVV office

  nodes.kjemi-dsw = mkRouter "kjemi-dsw (NTNU, Kjemi)" {
    interfaceGroups = [ ["wan1"] ["eth1"] ];
    connections.eth1 = mkConnection "kjemi-375-sw" "uplink";
    interfaces.eth1.network = "ntnu-guest";
  };

  nodes.kjemi-375-sw = mkSwitch "kjemi-375-sw (NTNU)" {
    interfaceGroups = [ [ "uplink" "I18" ] [ "C15" "I17" "koserom" ] ];
    connections = {
      I18 = mkConnection "ludvigsen" "em1";
      C15 = mkConnection "ambidextrous" "port1";
      I17 = mkConnection "skrot" "enp2s0";
      koserom = mkConnection "sanctuary" "ethernet_0";
    };
  };

  nodes.ludvigsen = mkRouter "ludvigsen" {
    deviceIcon = "${pkgs.super-tiny-icons}/share/icons/SuperTinyIcons/svg/freebsd.svg";

    interfaceGroups = [ [ "em1" ] [ "em0" ] [ "tap0" ] ];

    connections.em0 = mkConnection "ambidextrous" "port2";
    connections.tap0 = mkConnection "lupine-5" "tap0";

    interfaces.tap0 = {
      network = "site-vpn";
      virtual = true;
      icon = "${pkgs.super-tiny-icons}/share/icons/SuperTinyIcons/svg/openvpn.svg";
    };

    interfaces.em1.network = "ntnu-guest";
    interfaces.em0.network = "pvv";
  };

  nodes.ambidextrous = mkSwitch "ambidextrous" {
    interfaceGroups = [ (lib.genList (i: "port${toString (i + 1)}") 5) ];
    connections = {
      port3 = mkConnection "georg" "eno1";
      port4 = mkConnection "brzeczyszczykiewicz" "eno1";
      port5 = mkConnection "terminal-room-switch" "port1";
    };
  };

  nodes.terminal-room-switch = mkSwitch "Terminal room switch" {
    interfaceGroups = [ (lib.genList (i: "port${toString (i + 1)}") 7) ];
    connections = {
      port2 = mkConnection "demiurgen" "eno1";
      port3 = mkConnection "orchid" "enp35s0";
      port4 = mkConnection "wegonke" "enp4s0";
      port5 = mkConnection "kana" "ether1";
      port6 = mkConnection "principal" "re0";
      port7 = mkConnection "homeassistant" "end0";
    };
  };

  ### Openstack

  nodes.stackit = mkDevice "stackit" {
    interfaceGroups = [ [ "*" ] ];

    interfaces."*".network = "ntnu";
  };

  nodes.ildkule = {
    guestType = "openstack";
    parent = config.nodes.stackit.id;

    interfaces.ens3.network = "ntnu";
  };
  nodes.gluttony = {
    guestType = "openstack";
    parent = config.nodes.stackit.id;

    interfaces.ens3.network = "ntnu";
  };
}
