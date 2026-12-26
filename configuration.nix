# Now with Git! Now using a single script that handles automatic versioning!
# Test version to test script

# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, pkgs, ... }:
let
	unstable = import <nixos-unstable> { config.allowUnfree = true; };
in
{

nixpkgs.config.permittedInsecurePackages = [
                "electron-39.8.10"
		"docker-28.5.2"
              ];


  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ./owon-vds1022.nix
      ./freecad-mcp.nix # Claude Code <-> FreeCAD bridge (addon + MCP server)
      ./music.nix # Roland FP-10 MIDI: qsynth + FluidR3 soundfont
      ./display.nix # GNOME variable refresh rate (VRR) for the Samsung G7
      ./sim-input.nix # udev fix so the ODDOR handbrake is usable as a joystick
      ./vr.nix # Quest 2 streaming via WiVRn (OpenXR) for BeamNG (native Linux build)
      ./gpu-screen-recorder.nix # Instant replay (ShadowPlay-style), Alt+Z overlay
      ./vmware-usb-passthrough.nix # netgear-vm / netgear-host: move USB Wi-Fi between host and VMs
      ./swap.nix # 16 GiB swap file (host had none; froze under VM memory load 2026-12-23)
      ./soundboard.nix # Stream Deck soundboard: "Soundboard FX" sink + "Mic + Soundboard" virtual mic
      ./arduino.nix # Arduino IDE/CLI on the host + udev for Giga DFU uploads (no VM passthrough)
      ./streamdeck.nix # Stream Deck XL: streamdeck-ui autostart + ydotool/playerctl helpers (Windows layout port)
    ];

  # Enable All Hardware
  # hardware.enableAllHardware = true;

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Use latest kernel.
	#boot.kernelPackages = pkgs.linuxPackages_latest;
   	boot.kernelPackages = pkgs.linuxPackages_6_18;
	#boot.kernelPackages = pkgs.linuxPackages_6_12;
  networking.hostName = "nixos"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.
 
  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "America/New_York";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };



#/*
  # Enable the X11 windowing system.
   services.xserver.enable = true;

  # Enable the Gnome Desktop Environment.
   services.xserver.displayManager.gdm.enable = true; # Display  Manager
   services.xserver.desktopManager.gnome.enable = true; # Standard Desktop Window Manager (Gnome)

#*/


# Mouse Fix
environment.sessionVariables = {
  MUTTER_DEBUG_DISABLE_HW_CURSORS = "1";
};


/*

  # Enable Plasma 
    services.desktopManager.plasma6.enable = true;

    # Default display manager for Plasma
    services.displayManager.sddm.enable = true;

    # Optionally enable xserver
    services.xserver.enable = true;


*/



  /*
    services.xserver.desktopManager.gnome = {
    enable = true;
    extraGSettingsOverridePackages = [ pkgs.mutter ];
    extraGSettingsOverrides = ''
      [org.gnome.mutter.wayland]
      xwayland-allow-grabs=true
      xwayland-grab-access-rules=['parsecd']
    '';
  };
  */

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };
 
  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  # sound.enable = true;
  hardware.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

    # use the example session manager (no others are packaged yet so this is enabled by default,
    # no need to redefine it in your config for now)
    #media-session.enable = true;
  };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.echo = {
    isNormalUser = true;
    description = "Alex Evans";
    extraGroups = [ "networkmanager" "wheel" ];
    packages = with pkgs; [
    # firefox
    # vivaldi
    # thunderbird
    ];
  };
  
  /*
  # Enable automatic login for the user.
  services.xserver.displayManager.autoLogin.enable = true;
  services.xserver.displayManager.autoLogin.user = "echo";
  */

  # Workaround for GNOME autologin: https://github.com/NixOS/nixpkgs/issues/103746#issuecomment-945091229
  systemd.services."getty@tty1".enable = false;
  systemd.services."autovt@tty1".enable = false;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
     	vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
     	# vivaldi #browser
     	# zen-browser
	# bitwarden-desktop #Password Storage
     	# codex
	unstable.claude-code
	obsidian # Open source not taking network app
     	gromit-mpx # Screen drawing tool
     	remmina # Remote Desktop Client
	git
	# gnomeExtensions.paperwm
     	firefox
     	chromium
     	# nvidia-x11
     	# nvidia-settings
     	# nvidia-persistenced
     	# networkmanager-openvpn
     	# openvpn3
     	# beammp-launcher      
     	# asusctl
	# docker # Virtualization and container software - Now declared below
     	qelectrotech # FOSS 2D Electrical Cad Alternative
	discord
	unstable.vesktop # Discord client using Chromium WebRTC; plays streams the official client can't decode (error 2012). From unstable since 25.11 lags behind and Vesktop warns when outdated
     	libreoffice # FOSS Microsoft Office Alternative
	librecad # FOSS 2D Cad Alternative
	freecad
	bambu-studio # Bambu Lab 3D printer slicer
	unstable.orca-slicer # Bambu-compatible slicer (fork of Bambu Studio)
	nmap
	antigravity # Google ai client

	cifs-utils # installed for testing network drive  
	inkscape #SVG Editor
	wireshark #Network Browser
	vscode # Visual Studio Code IDE
	streamdeck-ui # Streamdeck Linux UI (And app?) 
	# chatgpt # Chat GPT desktop app
	hardinfo2 # System information and benchmark tool
];

# nixpkgs.config.allowUnsupportedSystem = true;

#test
# programs.openvpn3.enable = true;


programs.nix-ld.enable = true;
programs.nix-ld.libraries = with pkgs; [
  stdenv.cc.cc.lib
  zlib
  openssl
  curl
  glib
  # Add other missing libraries here if the agent still fails to load
];


#/*
# Enable VMWare
   virtualisation.vmware.host.enable = true;
   virtualisation.vmware.host.extraConfig = ''
    prefvmx.minVmMemPct = "100"
    prefvmx.useRecommendedLockedPageSize = "TRUE"
  '';
  # virtualisation.vmware.host.enable = true;
  #	virtualisation.vmware.host.package = (pkgs.vmware-workstation.overrideAttrs rec {
#		src = ./vmware.bundle;
#		  unpackPhase = let
#	    vmware-unpack-env = pkgs.buildFHSEnv rec {
#	      name = "vmware-unpack-env";
#	      targetPkgs = pkgs: [ pkgs.zlib ];
#	    };
#	  in ''
#	    ${vmware-unpack-env}/bin/vmware-unpack-env -c "sh ${src} --extract unpacked"
#	    # If you need it, copy the enableMacOSGuests stuff here as well.
#	  '';
#	});  
#*/


# Virtualbox for when an open source hypervisor is preferred. 
  # virtualisation.virtualbox.host.enable = true;


# Enable Docker daemon
virtualisation.docker.enable = true;

hardware.nvidia-container-toolkit.enable = true;



#/*
# Enable Steam
   programs.steam.enable = true;
  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
   programs.mtr.enable = true;
   programs.gnupg.agent = {
     enable = true;
     enableSSHSupport = true;
   };
#*/

  # List services that you want to enable:



/* #Gnome Rdp
# Enable the GNOME RDP components
services.gnome.gnome-remote-desktop.enable = true;

# Ensure the service starts automatically at boot so the settings panel appears
systemd.services.gnome-remote-desktop = {
  wantedBy = [ "graphical.target" ];
};


# Open the default RDP port (3389)
networking.firewall.allowedTCPPorts = [ 3389 ];
*/


#services.displayManager.autologin.enable = false;
#services.getty.autologinUser = null;


#/*
# Enable Nvidia

 # Enable OpenGL
  hardware.graphics = {
    enable = true;
  };

  # Load nvidia driver for Xorg and Wayland
  services.xserver.videoDrivers = ["nvidia"];

  hardware.nvidia = {

    # Modesetting is required.
    modesetting.enable = true;

    # Nvidia power management. Experimental, and can cause sleep/suspend to fail.
    # Enable this if you have graphical corruption issues or application crashes after waking
    # up from sleep. This fixes it by saving the entire VRAM memory to /tmp/ instead 
    # of just the bare essentials.
    powerManagement.enable = false;

    # Fine-grained power management. Turns off GPU when not in use.
    # Experimental and only works on modern Nvidia GPUs (Turing or newer).
    powerManagement.finegrained = false;

    # Use the NVidia open source kernel module (not to be confused with the
    # independent third-party "nouveau" open source driver).
    # Support is limited to the Turing and later architectures. Full list of 
    # supported GPUs is at: 
    # https://github.com/NVIDIA/open-gpu-kernel-modules#compatible-gpus 
    # Only available from driver 515.43.04+
    open = true;

    # Enable the Nvidia settings menu,
	# accessible via `nvidia-settings`.
    nvidiaSettings = true;

    # Optionally, you may need to select the appropriate driver version for your specific GPU.
    # 2026-12-15: 595 driver, version + hashes copied from nixos-unstable's "production"
    # branch (25.11 tops out at 580.142 on every branch). mkDriver is 25.11's own
    # NVIDIA builder, so the module is compiled against our 6.18 kernel. Trying to fix
    # GNOME screen capture on NVIDIA ("Format negotiation failed" → black torn line
    # in Vesktop/browser streams, GNOME recorder fails to start).
    # To roll back: comment this block out and uncomment the `.beta` line below.
    package = config.boot.kernelPackages.nvidiaPackages.mkDriver {
      version = "595.112.07";
      sha256_64bit = "sha256-Gjjs1Tii2mIypzMBhAY69Z6fyUbJCMylVb0HkJhIufA=";
      sha256_aarch64 = "sha256-7qQuOKX9xS/wpKa+bEOqsS2euJjJu182vl+6UU6bxR0=";
      openSha256 = "sha256-nQnXGCcvo4i7eGaVft3Xc9dRUPPH0v9Zi87cfI4i/Ys=";
      settingsSha256 = "sha256-2bWSou/9J3EojhSRXBol/+yGGu2XZ6EuCptb5qXHM14=";
      persistencedSha256 = "sha256-cGMEUXN7WPu822zZDLTSu6Owj8VXG4PNmhe9oKqMMKI=";
    };
    #package = config.boot.kernelPackages.nvidiaPackages.beta;
    #package = config.boot.kernelPackages.nvidiaPackages.stable;
    #package = config.boot.kernelPackages.nvidiaPackages.production;

/* #Test for X11 on Omen Laptop
	prime = {
      # This forces the NVIDIA GPU to do all the rendering. 
      # (Great for performance and fixing black screens, but drains battery faster).
      sync.enable = true; 

      # Replace these with your translated Bus IDs from Step 1!
      amdgpuBusId = "PCI:6:0:0"; 
      nvidiaBusId = "PCI:1:0:0";
    };
*/

  };
#*/

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  networking.firewall.allowedUDPPorts = [ 2021 ]; # Bambu printer LAN discovery (SSDP)
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.11"; # Did you read the comment?

} # Test to see if the thing works now
