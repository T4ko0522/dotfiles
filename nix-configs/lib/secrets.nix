{ config, lib, ... }:
let
  host = config.networking.hostName;
  publicKey = ../../secrets/hosts + "/${host}.pub";
in
{
  age = {
    identityPaths = [ "/etc/agenix/host.key" ];
    rekey = {
      storageMode = "local";
      localStorageDir = ../../secrets + "/rekeyed/${host}";
      hostPubkey = lib.mkIf (builtins.pathExists publicKey) publicKey;
      # age-plugin-yubikey 0.6 の tagpq は agenix-rekey の自動抽出対象外。
      extraEncryptionPubkeys = [
        (lib.removeSuffix "\n" (builtins.readFile ../../secrets/recipients/main.pub))
        (lib.removeSuffix "\n" (builtins.readFile ../../secrets/recipients/backup.pub))
      ];
    };
  };

  assertions = [
    {
      assertion = config.age.secrets == { } || builtins.pathExists publicKey;
      message = "Register secrets/hosts/${host}.pub before deploying secrets to ${host}.";
    }
  ];
}
