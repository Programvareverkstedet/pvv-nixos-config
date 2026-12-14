{ config, pkgs, values, ... }:
let
  inherit (config.lib.topology) mkDevice mkRouter mkConnection;
in {
  nodes.balduzius = mkDevice "balduzius" {
    guestType = "proxmox";
    parent = config.nodes.powerpuff-cluster.id;
    deviceIcon = "${pkgs.super-tiny-icons}/share/icons/SuperTinyIcons/svg/debian.svg";

    interfaceGroups = [ [ "ens18" ] ];
    interfaces.ens18 = {
      network = "pvv";
      mac = "00:0c:29:de:05:0f";
      addresses = [
        "129.241.210.192"
        "2001:700:300:1900::192"
      ];
      gateways = [
        values.hosts.gateway
        values.hosts.gateway6
      ];
    };

    services = {
      kdc = {
        name = "Heimdal KDC";
        info = "kdc.pvv.ntnu.no";
        details.kdc.text = "0.0.0.0:88";
        details.kpasswd.text = "0.0.0.0:464";
      };
    };
  };

  nodes.sunset = mkDevice "sunset" {
    guestType = "proxmox";
    parent = config.nodes.powerpuff-cluster.id;
    deviceType = "loginbox";
    deviceIcon = "${pkgs.super-tiny-icons}/share/icons/SuperTinyIcons/svg/debian.svg";

    interfaceGroups = [ [ "ens18" ] ];
    interfaces.ens18 = {
      network = "pvv";
      mac = "bc:24:11:70:78:46";
      addresses = [
        "129.241.210.176"
        "2001:700:300:1900::1:9"
      ];
      gateways = [
        values.hosts.gateway
        values.hosts.gateway6
      ];
    };
  };

  nodes.microbel = mkDevice "microbel" {
    deviceIcon = "${pkgs.super-tiny-icons}/share/icons/SuperTinyIcons/svg/debian.svg";

    hardware.info = "Supermicro X8ST3";

    interfaceGroups = [ [ "eth0" "eth1" ] ];
    interfaces.eth0 = {
      mac = "00:25:90:24:76:2c";
      addresses = [
        "129.241.210.179"
        "2001:700:300:1900::1:2"
      ];
      gateways = [
        values.hosts.gateway
        values.hosts.gateway6
      ];
    };

    services = {
      dovecot = {
        name = "Dovecot";
        info = "imap.pvv.ntnu.no pop.pvv.ntnu.no";
        icon = "${pkgs.super-tiny-icons}/share/icons/SuperTinyIcons/svg/dovecot.svg";
        details.imap.text = "0.0.0.0:993";
        details.pop3.text = "0.0.0.0:995";
      };

      exim4 = {
        name = "Exim4";
        info = "mail.pvv.ntnu.no mailhost.pvv.ntnu.no";
        details.smtp.text = "0.0.0.0:25";
        details.smtps.text = "0.0.0.0:465";
        details.starttls.text = "0.0.0.0:587";
      };

      nfs = {
        name = "NFS";
        info = "homepvv.pvv.ntnu.no";
        details.rpcbind.text = "0.0.0.0:111";
      };
    };
  };

  nodes.innovation = mkDevice "innovation" {
    deviceIcon = "${pkgs.super-tiny-icons}/share/icons/SuperTinyIcons/svg/freebsd.svg";

    hardware.info = "Dell Optiplex 9010";

    interfaceGroups = [ [ "em0" ] ];
    interfaces.em0 = {
      mac = "18:03:73:20:18:d3";
      addresses = [
        "129.241.210.214"
        "2001:700:300:1900::1:56"
      ];
      gateways = [
        values.hosts.gateway
        values.hosts.gateway6
      ];
    };
    services = {
      minecraft = {
        name = "Minecraft";
        icon = "services.minecraft";
        info = "minecraft.pvv.ntnu.no";
        details.listen.text = "0.0.0.0:25565";
        details.directory.text = "/srv/minecraft-pvv";
      };
    };
  };

  nodes.principal = mkDevice "principal" {
    deviceIcon = "${pkgs.super-tiny-icons}/share/icons/SuperTinyIcons/svg/freebsd.svg";

    interfaceGroups = [ [ "re0" ] ];
    interfaces.re0 = {
      mac = "50:e5:49:52:af:61";
      addresses = [
        "129.241.210.233"
        "2001:700:300:1900::4:233"
      ];
      gateways = [
        values.hosts.gateway
        values.hosts.gateway6
      ];
    };
  };

  nodes.homeassistant = mkDevice "homeassistant" {
    deviceIcon = "services.home-assistant";

    hardware.info = "Raspberry Pi 4B";

    interfaceGroups = [ [ "end0" ] ];
    interfaces.end0 = {
      mac = "e4:5f:01:a7:7f:22";
      addresses = [
        "129.241.210.229"
        "2001:700:300:1900::4:229"
      ];
      gateways = [
        values.hosts.gateway
        values.hosts.gateway6
      ];
    };
  };

  nodes.sleipner = mkDevice "sleipner" {
    deviceIcon = "${pkgs.super-tiny-icons}/share/icons/SuperTinyIcons/svg/debian.svg";

    interfaceGroups = [ [ "eno1" "enp2s0" ] ];
    interfaces.enp2s0 = {
      mac = "00:25:90:57:35:8e";
      addresses = [
        "129.241.210.193"
        "2001:700:300:1900:fab:cab:dab:7ab"
      ];
      gateways = [
        values.hosts.gateway
        values.hosts.gateway6
      ];
    };
  };

  nodes.isvegg = mkDevice "isvegg" {
    deviceIcon = "${pkgs.super-tiny-icons}/share/icons/SuperTinyIcons/svg/debian.svg";

    interfaceGroups = [ [ "eno1" ] ];
    interfaces.eno1 = {
      mac = "30:85:a9:95:a0:b7";
      addresses = [
        "129.241.210.175"
        "2001:700:300:1900::1:a"
      ];
      gateways = [
        values.hosts.gateway
        values.hosts.gateway6
      ];
    };

    services = {
      mapcrafter = {
        name = "Mapcrafter Minecraft Map";
        info = "http://isvegg.pvv.ntnu.no/kart/";
        details.directory.text = "/scratch/mckart/kart";
      };
      gophernicus = {
        name = "Gophernicus";
        info = "gopher://gopher.pvv.ntnu.no/";
        details.directory.text = "/var/gopher";
      };
    };
  };


  nodes.torskas = mkDevice "torskas" {
    deviceIcon = "${pkgs.super-tiny-icons}/share/icons/SuperTinyIcons/svg/arch_linux.svg";

    hardware.info = "Raspberry Pi 4B";

    interfaceGroups = [ [ "wlan0" ] ];
    interfaces.wlan0 = {
      network = "kana-nat";
      mac = "dc:a6:32:bf:2c:86";
    };
  };

  nodes.wegonke = mkDevice "wegonke" {
    deviceType = "terminal";
    deviceIcon = "${pkgs.super-tiny-icons}/share/icons/SuperTinyIcons/svg/debian.svg";

    hardware.info = "ASUSTeK G11CD-K";

    interfaceGroups = [ [ "enp4s0" ] ];
    interfaces.enp4s0 = {
      mac = "70:4d:7b:a3:32:57";
      addresses = [
        "129.241.210.218"
        "2001:700:300:1900::1:218"
      ];
      gateways = [
        values.hosts.gateway
        values.hosts.gateway6
      ];
    };
  };

  nodes.demiurgen = mkDevice "demiurgen" {
    deviceType = "terminal";
    deviceIcon = "${pkgs.super-tiny-icons}/share/icons/SuperTinyIcons/svg/debian.svg";

    interfaceGroups = [ [ "eno1" ] ];
    interfaces.eno1 = {
      mac = "18:03:73:1f:f4:1f";
      addresses = [
        "129.241.210.201"
        "2001:700:300:1900::201"
      ];
      gateways = [
        values.hosts.gateway
        values.hosts.gateway6
      ];
    };
  };

  nodes.sanctuary = mkDevice "sanctuary" {
    deviceType = "terminal";
    deviceIcon = "${pkgs.super-tiny-icons}/share/icons/SuperTinyIcons/svg/windows.svg";

    interfaceGroups = [ [ "ethernet_0" ] ];
    interfaces.ethernet_0 = {
      mac = "d4:5d:64:7f:ef:ff";
      gateways = [
        values.hosts.gateway
        values.hosts.gateway6
      ];
    };
  };

  nodes.orchid = mkDevice "orchid" {
    deviceType = "terminal";
    deviceIcon = "${pkgs.super-tiny-icons}/share/icons/SuperTinyIcons/svg/debian.svg";

    hardware.info = "Ryzen1600 Nvidia GTX 1060";

    interfaceGroups = [ [ "enp35s0" ] ];
    interfaces.enp35s0 = {
      mac = "4c:cc:6a:f9:d8:d3";
      addresses = [
        "129.241.210.210"
        "2001:700:300:1900::210"
      ];
      gateways = [
        values.hosts.gateway
        values.hosts.gateway6
      ];
    };
  };

  nodes.mirage = mkDevice "mirage" {
    guestType = "proxmox";
    parent = config.nodes.powerpuff-cluster.id;
    deviceType = "loginbox";
    deviceIcon = "${pkgs.super-tiny-icons}/share/icons/SuperTinyIcons/svg/debian.svg";

    interfaceGroups = [ [ "ens18" ] ];
    interfaces.ens18 = {
      network = "pvv";
      mac = "bc:24:11:d4:5a:bf";
      addresses = [
        "129.241.210.181"
        "2001:700:300:1900::181"
      ];
      gateways = [
        values.hosts.gateway
        values.hosts.gateway6
      ];
    };
  };

  nodes.smask = mkDevice "smask" {
    guestType = "proxmox";
    parent = config.nodes.powerpuff-cluster.id;

    interfaceGroups = [ [ "em0" ] ];
    interfaces.em0 = {
      network = "pvv";
      mac = "bc:24:11:e7:27:13";
      addresses = [
        "129.241.210.242"
        "129.241.210.211"
        "2001:700:300:1900::242"
      ];
      gateways = [
        values.hosts.gateway
        values.hosts.gateway6
      ];
    };

    services = {
      nsd = {
        name = "NSD";
        info = "Authoritative DNS for pvv.ntnu.no";
        details.listen.text = "0.0.0.0:53";
      };
    };
  };

  nodes.knutsen = mkDevice "knutsen" {
    deviceIcon = "${pkgs.super-tiny-icons}/share/icons/SuperTinyIcons/svg/freebsd.svg";

    interfaceGroups = [ [ "em0" ] ];
    interfaces.em0 = {
      network = "pvv";
      mac = "6c:62:6d:a2:2a:cf";
      addresses = [
        "129.241.210.190"
        "129.241.210.191"
      ];
      gateways = [
        values.hosts.gateway
      ];
    };

    services = {
      dhcpd = {
        name = "ISC DHCP";
        details.listen.text = "0.0.0.0:67";
      };
      tftpd = {
        name = "TFTP (netboot)";
        details.listen.text = "0.0.0.0:69";
      };
    };
  };

  nodes.kana = mkRouter "kana" {
    hardware.info = "MikroTik cAP ac";

    interfaceGroups = [ [ "ether1" ] [ "wlan" ] ];
    connections.wlan = mkConnection "torskas" "wlan0";

    interfaces.ether1 = {
      network = "pvv";
      mac = "74:4d:28:bc:f1:c2";
      addresses = [
        "129.241.210.219"
        "2001:700:300:1900::219"
      ];
      gateways = [
        values.hosts.gateway
        values.hosts.gateway6
      ];
    };
    interfaces.wlan = {
      network = "kana-nat";
      addresses = [ "192.168.88.1" ];
    };
  };
}
