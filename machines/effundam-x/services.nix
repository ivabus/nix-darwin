args@{
  pkgs,
  lib,
  config,
  secrets,
  helpers,
  ...
}:
let
  monstream_dir = "/Users/ivabus/mon/monlearner-streaming";

  web_daemons = [
    {
      name = "sonarr";
      command = "${pkgs.sonarr}/bin/Sonarr";
      expose = true;
      port = 8989;
      unprivileged = true;
    }
    {
      name = "prowlarr";
      command = "${helpers.no_check pkgs.prowlarr}/bin/Prowlarr";
      expose = false;
      unprivileged = true;
    }
    {
      name = "flaresolverr";
      command = "${pkgs.flaresolverr.overrideAttrs { postPatch = ""; }}/bin/flaresolverr";
      unprivileged = true;
      expose = false;
      workingDirectory = "/Users/ivabus/Flaresolverr";
    }

    {
      name = "attic";
      command = "${pkgs.attic-server}/bin/atticd --config ${pkgs.writeText "atticd.toml" secrets.attic.conf}";
      expose = true;
      unprivileged = true;
      port = 7648;
      workingDirectory = "/Users/ivabus/";
    }

    {
      name = "rustversebot";
      command = "${
        args.rustversebot.packages.${pkgs.stdenv.hostPlatform.system}.rustversebot
      }/bin/rustversebot";
      environment = {
        TELOXIDE_TOKEN = secrets.teloxide-token;
        BOT_ADMIN_ID = secrets.telegram-admin-id;
        BOT_CONFIG_PATH = "/Users/ivabus/config.toml";
        BOT_WEB_BIND = "0.0.0.0:11234";
        BOT_WEB_ADMIN_TOKEN = secrets.rustversebot-web-admin-token;
        TURSO_DATABASE_URL = "file:rustversebot.db";
      };
      unprivileged = true;
      expose = false;
      workingDirectory = "/Users/ivabus/";
    }

    {
      name = "kavita";
      command = "/Users/ivabus/Kavita/Kavita";
      expose = true;
      unprivileged = true;
      workingDirectory = "/Users/ivabus/Kavita";
      port = 5001;
    }

    {
      name = "mon";
      command = "/Users/ivabus/monbooru -config /Users/ivabus/monbooru.toml";
      unprivileged = true;
      expose = true;
      workingDirectory = "/Users/ivabus/mon";
      port = 8455;
      maxFiles = 131072;
    }
    {
      name = "monl";
      command = "/Users/ivabus/monloader -config /Users/ivabus/monloader.toml";
      unprivileged = true;
      expose = true;
      workingDirectory = "/Users/ivabus/mon";
      port = 8456;
    }
    {
      name = "monw";
      command = "/Users/ivabus/monworker --provider coremlv2";
      unprivileged = true;
      expose = false;
      workingDirectory = "/Users/ivabus/mon";
      environment = {
        MONWORKER_MONBOORU_URL = "http://127.0.0.1:8455";
      };
    }
    {
      name = "rubezh";
      command = "/Users/ivabus/rubezh/start";
      unprivileged = true;
      expose = false;
      workingDirectory = "/Users/ivabus";
    }
    {
      name = "monbot";
      command = "${pkgs.python3}/bin/python3 /Users/ivabus/mon/monbot/launch.py";
      unprivileged = true;
      expose = false;
      workingDirectory = "/Users/ivabus/mon/monbot";
      startWhenFileExists = "/Users/ivabus/mon/monbot/telegram.token";
      environment = {
        TELEGRAM_USER_IDS = secrets.telegram-admin-id;
        MONBOORU_URL = "http://127.0.0.1:8455";
        SCORER_URL = "http://127.0.0.1:18457";
      };
    }
    {
      name = "monstream";
      command = lib.concatStringsSep " " [
        "${pkgs.python3}/bin/python3"
        "${monstream_dir}/monbooru-streaming/import_danbooru.py"
        "--device metal"
        "--monbooru-config ${monstream_dir}/.monlearner/monbooru.json"
        "--danbooru-config ${monstream_dir}/.monlearner/danbooru.json"
        "--ffmpeg ${pkgs.ffmpeg}/bin/ffmpeg"
      ];
      unprivileged = true;
      expose = false;
      workingDirectory = monstream_dir;
      startInterval = 15 * 60;
    }
  ];

  web_daemon_to_caddy =
    daemon:
    if daemon.expose then
      ''
        http://${daemon.name}.ivabus.dev {
            reverse_proxy 127.0.0.1:${toString daemon.port}
        }
      ''
    else
      "";

  base_caddy_config = [
    (lib.replaceStrings
      [ "@STORAGE_PRIVATE_BASIC_AUTH@" ]
      [ secrets.caddy.storage-private-basic-auth ]
      (builtins.readFile ./Caddyfile)
    )
  ];

  daemon =
    {
      name,
      command,
      unprivileged ? false,
      workingDirectory ? null,
      environment ? { },
      packages ? [ ],
      startInterval ? null,
      startWhenFileExists ? null,
      maxFiles ? 65535,
      ...
    }:
    let
      logDir = if unprivileged then "/Users/ivabus/Library/Logs" else "/var/log";
    in
    {
      "${name}" = {
        inherit command;
        environment = (lib.optionalAttrs unprivileged { HOME = "/Users/ivabus"; }) // environment;
        path = packages;
        serviceConfig = lib.mkMerge [
          {
            KeepAlive =
              if startWhenFileExists == null then
                startInterval == null
              else
                { PathState."${startWhenFileExists}" = true; };
            RunAtLoad = startWhenFileExists == null;
            ThrottleInterval = 10;
            StandardOutPath = "${logDir}/${name}.out.log";
            StandardErrorPath = "${logDir}/${name}.err.log";
            WorkingDirectory = workingDirectory;
            HardResourceLimits.NumberOfFiles = maxFiles;
            SoftResourceLimits = lib.mkIf (maxFiles > 65535) { NumberOfFiles = maxFiles; };
          }
          (lib.mkIf (startInterval != null) {
            StartInterval = startInterval;
          })
          (lib.mkIf unprivileged {
            UserName = "ivabus";
            GroupName = "staff";
          })
        ];
      };
    };
in
{
  launchd.daemons = lib.mkMerge (
    (web_daemons |> map daemon)
    ++ [
      (
        let
          home = "/Users/ivabus";
          base = "${home}/mon";
          release = "${base}/scorer-release";
          recommendation = "${base}/monbooru-recommendation";
          db = "${base}/monembeddb";
          tokenFile = "${recommendation}/scorer.token";
          identity = {
            UserName = "ivabus";
            GroupName = "staff";
            RunAtLoad = true;
            KeepAlive = true;
            ThrottleInterval = 10;
          };
        in
        {
          monlearner-scorer.serviceConfig = identity // {
            ProgramArguments = [
              "${release}/launch-scorer.sh"
              "--device"
              "metal"
              "--embedding-batch"
              "2"
              "--http"
              "127.0.0.1:18457"
              "4"
              tokenFile
            ];
            WorkingDirectory = recommendation;
            StandardOutPath = "${recommendation}/scorer.out.log";
            StandardErrorPath = "${recommendation}/scorer.err.log";
            EnvironmentVariables = {
              HOME = home;
              MONEMBEDDB_URL = "http://127.0.0.1:18458";
            };
          };
          monembeddb.serviceConfig = identity // {
            ProgramArguments = [
              "${db}/monembeddb"
              "serve"
            ];
            WorkingDirectory = db;
            StandardOutPath = "${db}/logs/out.log";
            StandardErrorPath = "${db}/logs/err.log";
            EnvironmentVariables = {
              HOME = home;
              MONEMBEDDB_BIND = "127.0.0.1:18458";
              MONEMBEDDB_DIR = "${db}/data";
              MONEMBEDDB_RUNTIME_TOKEN_FILE = tokenFile;
              MONEMBEDDB_RUNTIME_URL = "http://127.0.0.1:18457";
            };
          };
        }
      )
    ]
  );

  security.sudo.extraConfig = lib.mkAfter ''
    ivabus ALL=(root) NOPASSWD: /bin/launchctl kickstart -k system/org.nixos.monstream
  '';

  services.yggdrasil = {
    enable = true;
    config = secrets.yggdrasil."${config.networking.hostName}";
  };

  services.caddy-darwin = {
    enable = true;
    raw_parts = base_caddy_config ++ (web_daemons |> map web_daemon_to_caddy);
  };

  services.erai-proxy = {
    enable = true;
    erai = {
      token = secrets.erai-raws-token;
      resolution = "1080p";
      subtitles = [ "us" ];
    };
  };
}
