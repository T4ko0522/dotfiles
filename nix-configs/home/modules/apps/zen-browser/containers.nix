let
  workContainerId = 20;
  personalContainerId = 21;
in
{
  programs.zen-browser.profiles.default = {
    containers = {
      work = {
        id = workContainerId;
        color = "blue";
        icon = "briefcase";
      };
      personal = {
        id = personalContainerId;
        color = "purple";
        icon = "fingerprint";
      };
    };

    spaces = {
      Work = {
        id = "323cf88e-319e-4f1c-9cce-d8f8a170fc98";
        container = workContainerId;
        routes.github-t4ko = {
          reference = ''^https?://github\.com/(orgs/)?T4ko0522([/?#]|$)'';
          matchType = "regex";
        };
      };
      Personal = {
        id = "f819a5ee-e0c0-4f90-8317-e20ca7afedb4";
        container = personalContainerId;
      };
    };
  };
}
