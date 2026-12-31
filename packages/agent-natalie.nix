{
  lib,
  fetchurl,
  python3Packages,
}:

let
  # agent-natalie targets the mcp 1.x API (FastMCP); nixpkgs ships 2.x,
  # where FastMCP became MCPServer. Downgrade via override - 2.3.0's dep
  # set covers 1.30.0 except httpx-sse/pydantic-settings, added back.
  # FIXME: drop when nixpkgs mcp and agent-natalie realign on one major
  mcp1 = python3Packages.mcp.overridePythonAttrs (old: rec {
    version = "1.30.0";
    src = fetchurl {
      url = "https://files.pythonhosted.org/packages/ba/93/0142dc84a666daf8ad51a34268f34c12fd6fda4f3810c4be2504eecc8212/mcp-1.30.0.tar.gz";
      hash = "sha256-RFQUYl/OXClfqlBbsRus7OZhq29AKNV8k121eCC3o+Q=";
    };
    propagatedBuildInputs = (old.propagatedBuildInputs or [ ]) ++ [
      python3Packages.httpx-sse
      python3Packages.pydantic-settings
    ];
    # 2.3.0's test suite needs uv/websockets - not worth wiring for a downgrade
    doCheck = false;
  });
in
python3Packages.buildPythonApplication rec {
  pname = "agent-natalie";
  version = "0.1.37";
  pyproject = true;

  # sdist filename uses the underscored agent_natalie, so fetchPypi's
  # pname-derived URL 404s - pin the exact files.pythonhosted URL
  src = fetchurl {
    url = "https://files.pythonhosted.org/packages/0c/8e/74acde02cb90c6b6193730c3b48e224499a49e84ebc9ae33ace1eabe0b4d/agent_natalie-0.1.37.tar.gz";
    hash = "sha256-auGKAVU+3As3ahRIYxWlUpDgE8rtgxqy8KHQp80LGLM=";
  };

  build-system = [ python3Packages.hatchling ];

  dependencies =
    with python3Packages;
    [
      fastembed
      jinja2
      numpy
      python-frontmatter
      ruamel-yaml
      tomli-w
      typer
      watchdog
    ]
    ++ [ mcp1 ];

  pythonImportsCheck = [ "natalie" ];

  # first sync downloads the bge-small-en-v1.5 embedding model (~130 MB)
  # into fastembed's user cache at runtime; everything else stays offline
  meta = {
    description = "Offline personal assistant MCP server living in an Obsidian vault";
    homepage = "https://github.com/sjmgarnier/agent-natalie";
    license = lib.licenses.mit;
    mainProgram = "natalie";
    platforms = lib.platforms.unix;
  };
}
