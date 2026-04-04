{
  config,
  # pkgs,
  ...
}:
{

  services.prometheus.exporters = {
    node = {
      enable = true;
      openFirewall = true;
      extraFlags = [
        "--collector.disable-defaults"
        "--collector.meminfo"
        "--collector.netdev"
        "--collector.cpu"
      ];
    };
    process = {
      enable = true;
      openFirewall = true;
      settings.process_names = [
        { exe = [ "edgecore" ]; }
      ];
    };
  };

  services.cadvisor =
    let
      defaults = "advtcp,cpu_topology,cpuset,hugetlb,memory_numa,process,referenced_memory,resctrl,sched,tcp,udp";
      all = "advtcp,app,cpu,cpuLoad,cpu_topology,cpuset,disk,diskIO,hugetlb,memory,memory_numa,network,oom_event,percpu,perf_event,process,referenced_memory,resctrl,sched,tcp,udp";
      notNeeded = "advtcp,cpu_topology,cpuset,disk,diskIO,hugetlb,memory_numa,oom_event,percpu,perf_event,process,referenced_memory,resctrl,sched,tcp,udp"; # all - { cpu, cpuLoad, memory, network, app}
    in
    {
      enable = true;
      listenAddress = "0.0.0.0";
      extraOptions = [
        "--disable_metrics=${notNeeded}"
        "--storage_duration=1m0s" # Reducces memory usage
        "--housekeeping_interval=1s"
        "--max_housekeeping_interval=1s"
      ];
    };

  systemd.services.cadvisor.bindsTo = [ "containerd.service" ]; # If containerd (or any run-time) is not available at start then cAdvisor will fail.

  networking.firewall.allowedTCPPorts = [
    config.services.cadvisor.port
  ];

  # systemd.services.edgecore-pidstat =
  #   let
  #     # pidstat -u -r -p $(pidof edgecore) 1 > cpu_mem_edgecore-<delay>.tsv
  #     script = pkgs.writeShellScript "edgecore-pidstat" ''
  #       while ! ${pkgs.busybox}/bin/pidof edgecore >/dev/null 2>&1; do
  #         ${pkgs.busybox}/bin/sleep 1
  #       done
  #       ${pkgs.sysstat}/bin/pidstat -u -r -p $(${pkgs.busybox}/bin/pidof edgecore) 1 > ${config.services.kubeedge.dataDir}/cpu_mem_edgecore-$(${pkgs.busybox}/bin/date '+%Y-%m-%d-%H-%M-%S').tsv
  #     '';
  #   in
  #   {
  #     script = "${script}";
  #     # I need to manually start and stop the service
  #     # wantedBy = [ "multi-user.target" ];
  #     # after = [ "network.target" ];
  #   };

}
