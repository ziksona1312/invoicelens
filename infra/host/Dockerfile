# A local stand-in for an Ubuntu server: real systemd, real SSH, nothing else.
# Ansible connects to it over SSH exactly as it would to a VM or a cloud machine.
# See docs/adr/0006-ansible-target-host.md for why this is a container and not a VM.
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive \
    container=docker

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        systemd systemd-sysv dbus openssh-server sudo python3 python3-apt ca-certificates iproute2 \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Units that make no sense in a container (no consoles, no udev, no kernel modules).
RUN systemctl mask getty.target console-getty.service systemd-udevd.service \
        systemd-udev-trigger.service systemd-modules-load.service systemd-remount-fs.service \
    && systemctl disable ssh.socket \
    && systemctl enable ssh.service

# The user Ansible logs in as. UID 1000 matches the WSL user, so the bind-mounted public key
# keeps an owner that sshd accepts. Ubuntu images ship a "ubuntu" user with that UID: remove it.
RUN userdel -r ubuntu 2>/dev/null || true \
    && useradd --create-home --uid 1000 --shell /bin/bash ansible \
    && echo 'ansible ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/ansible \
    && chmod 0440 /etc/sudoers.d/ansible \
    && install -d -m 0700 -o ansible -g ansible /home/ansible/.ssh

STOPSIGNAL SIGRTMIN+3
CMD ["/sbin/init"]
