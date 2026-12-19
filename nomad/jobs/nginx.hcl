job "nginx" {
  datacenters = ["dc1"]
  type        = "service"
  priority    = 100  # High priority - starts first

  group "reverse-proxy" {
    count = 1

    # Move network to group level (fixes deprecation warning)
    network {
      mode = "host"
      port "http" {
        static = 80
      }
      port "https" {
        static = 443
      }
    }

    task "nginx" {
      driver = "raw_exec"

      config {
        command = "/usr/local/bin/hp"
        args = [
          "-c",
          "exec $NOMAD_TASK_DIR/reverse-proxy-hp"
        ]
      }

      # Launcher for the harry-potter reverse-proxy jail
      template {
        data        = file("nomad/jobs/scripts/reverse-proxy-hp.sh")
        destination = "local/reverse-proxy-hp"
        perms       = "755"
      }

      # Resource allocation
      resources {
        cpu    = 250
        memory = 256
      }

      # Logging
      logs {
        max_files     = 5
        max_file_size = 50
      }

      # Restart policy
      restart {
        interval = "5m"
        attempts = 3
        delay    = "15s"
        mode     = "fail"
      }
    }
  }

  # Constraint: Must run on FreeBSD
  constraint {
    attribute = "${attr.kernel.name}"
    value     = "freebsd"
  }

  # Note: Config and certificates are baked into the harry-potter image by
  # hp/reverse-proxy/Jailfile; rebuild the image before restarting this job.
  # Update strategy
  update {
    max_parallel      = 1
    min_healthy_time  = "10s"
    healthy_deadline  = "3m"
    progress_deadline = "10m"
    auto_revert       = true
    auto_promote      = false
  }

  # Spread across nodes
  spread {
    attribute = "${node.unique.id}"
    weight    = 100
  }
}
