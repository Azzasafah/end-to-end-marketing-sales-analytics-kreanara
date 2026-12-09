from pathlib import Path
import yaml


PROJECT_ROOT = Path(__file__).resolve().parent.parent


def load_config() -> dict:
    # Prefer local config.yaml when present so secrets never touch config.example.yaml.
    local_cfg = PROJECT_ROOT / "config" / "config.yaml"
    example_cfg = PROJECT_ROOT / "config" / "config.example.yaml"
    cfg_path = local_cfg if local_cfg.exists() else example_cfg

    with cfg_path.open("r", encoding="utf-8") as fh:
        config = yaml.safe_load(fh)

    paths = config["paths"]
    for key in ("raw_dir", "staging_db", "processed_dir", "sql_dir"):
        p = Path(paths[key])
        if not p.is_absolute():
            paths[key] = str(PROJECT_ROOT / p)

    return config
