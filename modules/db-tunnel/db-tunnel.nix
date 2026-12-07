{ pkgs, ... }:

let
  mkCloudSqlProxy = { description, instance, port }: {
    Unit = {
      Description = description;
      After = [ "db-bastion-tunnel.service" ];
      Requires = [ "db-bastion-tunnel.service" ];
    };

    Service = {
      Environment = [ "ALL_PROXY=socks5://127.0.0.1:1080" ];
      ExecStart = ''
        ${pkgs.google-cloud-sql-proxy}/bin/cloud-sql-proxy \
          --private-ip --auto-iam-authn \
          "${instance}?port=${toString port}"
      '';
      Restart = "on-failure";
      RestartSec = 5;
    };

    Install.WantedBy = [ "default.target" ];
  };
in
{
  home.packages = [ pkgs.google-cloud-sql-proxy ];

  systemd.user.services = {
    db-bastion-tunnel = {
      Unit = {
        Description = "SOCKS proxy through the db-bastion IAP tunnel";
        After = [ "network-online.target" ];
      };

      Service = {
        ExecStart = ''
          ${pkgs.google-cloud-sdk}/bin/gcloud compute ssh db-bastion \
            --project suitable-dev-358312 \
            --zone us-east1-b \
            --tunnel-through-iap \
            -- -N -D 1080 -o ServerAliveInterval=30 -o ExitOnForwardFailure=yes
        '';
        Restart = "on-failure";
        RestartSec = 5;
      };

      Install.WantedBy = [ "default.target" ];
    };

    cloud-sql-proxy = mkCloudSqlProxy {
      description = "Cloud SQL Proxy for cell-01-useast4";
      instance = "suitable-dev-358312:us-east4:cell-01-useast4";
      port = 5444;
    };

    cloud-sql-proxy-suitable-db-dev = mkCloudSqlProxy {
      description = "Cloud SQL Proxy for suitable-db-dev";
      instance = "suitable-dev-358312:us-central1:suitable-db-dev";
      port = 5445;
    };

    cloud-sql-proxy-sui-db = mkCloudSqlProxy {
      description = "Cloud SQL Proxy for sui-db";
      instance = "suitable-dev-358312:us-central1:sui-db";
      port = 5447;
    };
  };
}
