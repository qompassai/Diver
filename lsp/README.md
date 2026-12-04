<!-- /qompassai/Diver/lsp/README.md -->

<!-- Qompass AI Diver LSP Docs -->

<!-- Copyright (C) 2026 Qompass AI, All rights reserved -->

<!-- ---------------------------------------- -->

<div align="center">
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Abaplint</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/abaplint_ls.lua">abaplint_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/abaplint/abaplint">Abaplint LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g @abaplint/cli
```

</div>
  </blockquote>
</details>
  <details style="display: inline-block; text-align: left; max-width: 600px; width: 100%;">
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/ada/ada.svg"
           alt="ada" width="60" height="60" title="Ada" />
    </div>
    <strong>Ada</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ada_ls.lua">ada_ls</a>
      </li>
        <p>
      <a href="https://github.com/AdaCore/ada_language_server">Ada LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
mkdir -p ~/.local/src
cd ~/.local/src
wget https://github.com/alire-project/alire/releases/download/v2.0.2/alr-2.0.2-bin-x86_64-linux.zip
unzip alr-2.0.2-bin-x86_64-linux.zip
cp bin/alr ~/.local/bin/
mkdir -p ~/.config/alire
cat > ~/.config/alire/config.toml << 'EOF'
[settings]
cache_dir = "$XDG_CACHE_HOME/alire"
config_dir = "$XDG_CONFIG_HOME/alire"
toolchain_dir = "$XDG_DATA_HOME/alire/toolchains"
EOF
alr toolchain --select gnat_native
alr toolchain --select gprbuild
mkdir -p ~/tmp/als-install && cd ~/tmp/als-install
alr init --bin als_installer
cd als_installer
alr with ada_language_server
alr build --release
cp -v ~/.local/share/alire/builds/ada_language_server*/ada_language_server ~/.local/bin/
```

</div>
    </ul>
  </blockquote>
</details>
  <details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/agda/agda.svg"
           alt="agda" width="60" height="60" title="Agda" />
    </div>
    <strong>Agda</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/agda_ls.lua">agda_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://hackage.haskell.org/package/agda-language-server">Agda LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
git clone https://github.com/banacorn/agda-language-server && cd agda-language-server \
git submodule update --init --recursive && stack install
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/ai/hf.svg"
           alt="ai" width="60" height="60" title="AI" />
    </div>
    <strong>AI</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ai_ls.lua">ai_ls</a>
      </li>
            <p>
      <a href="https://github.com/SilasMarvin/lsp-ai">AI LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install lsp-ai -F llama_cpp -F cuda
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/copilot_ls.lua">copilot_ls</a>
      </li>
         <p>
      <a href="https://www.npmjs.com/package/@github/copilot-language-server">Copilot LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g @github/copilot-language-server@latest
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/text_ls.lua">text_ls</a>
      </li>
    </ul>
           <p>
      <a href="https://github.com/hangyav/textLSP">Text LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install git+https://github.com/PrithivirajDamodaran/Gramformer.git
```

</div>
  <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/vectorcode_ls.lua">vectorcode_ls</a>
      </li>
            <p>
      <a href="https://github.com/Davidyz/VectorCode">VectorCode LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install "VectorCode[all]"
```

</div>

  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Aiken</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/aiken_ls.lua">aiken_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/aiken-lang/aiken">Aiken LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Aiken -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install aiken
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Alloy</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/alloy_ls.lua">alloy_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for Alloy -->
    </p>
    <!-- VERIFY: install command for Alloy -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Angular</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/angular_ls.lua">angular_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://angular.dev/tools/language-service">Angular LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g @angular/language-server
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/ansible/ansible.svg"
           alt="ansible" width="60" height="60" title="Ansible" />
    </div>
    <strong>Ansible</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ansible_ls.lua">ansible_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/ansible/vscode-ansible">Ansible LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g @ansible/ansible-language-server
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/antlers/antlers.svg"
           alt="antlers" width="60" height="60" title="Antlers" />
    </div>
    <strong>Antlers</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/antlers_ls.lua">antlers_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://www.npmjs.com/package/antlers-language-server">Antlers LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g antlers-language-server@latest
```

</div>
  </blockquote>
</details>
  <details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/arduino/arduino.svg"
           alt="arduino" width="60" height="60" title="Arduino" />
    </div>
    <strong>Arduino</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
          <p>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/arduino_ls.lua">arduino_ls</a>
            </p>
      </li>
         <p>
      <a href="https://github.com/arduino/arduino-language-server">Arduino LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/arduino/arduino-language-server@latest
```

</div>
  </ul>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/assembly/assembly.svg"
           alt="assembly" width="60" height="60" title="Assembly" />
    </div>
    <strong>Assembly</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
          <p>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/asm_ls.lua">asm_ls</a>
            </p>
      </li>
        </ul>
        <p>
      <a href="https://github.com/bergercookie/asm-lsp">Assembly LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/bergercookie/asm-lsp asm-lsp
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/m68k_ls.lua">m68k_ls</a>
      </li>
        <p>
      <a href="https://github.com/grahambates/m68k-lsp">M68K Assembly LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g m68k-lsp-server@latest
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>ast-grep</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/astgrep_ls.lua">astgrep_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://ast-grep.github.io">ast-grep LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install ast-grep
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/astro/astro.svg"
           alt="astro" width="60" height="60" title="Astro" />
    </div>
    <strong>Astro</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/astro_ls.lua">astro_ls</a>
      </li>
    </ul>
       <p>
      <a href="https://www.npmjs.com/package/@astrojs/language-server">AstroJS LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g typescript@latest @astrojs/language-server@latest prettier@latest prettier-plugin-astro@latest
```

</div>
  </blockquote>
</details>
  <details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/atlas/atlas.svg"
           alt="atlas" width="60" height="60" title="Atlas" />
    </div>
    <strong>Atlas</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/atlas_ls.lua">atlas_ls</a>
      </li>
       <p>
      <a href="https://atlasgo.io/">Atlas LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
curl -sSf https://atlasgo.sh | sh
```

</div>
        </ul>
  </blockquote>
    </details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Atopile</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/atopile_ls.lua">atopile_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/atopile/atopile">Atopile LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install atopile
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>AutoHotkey</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/autohotkey_ls.lua">autohotkey_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/thqby/vscode-autohotkey2-lsp">AutoHotkey LSP Reference</a>
      <!-- VERIFY: upstream URL for AutoHotkey (unconfirmed) -->
    </p>
    <!-- VERIFY: install command for AutoHotkey -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g autohotkey_lsp
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Avalonia</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/avalonia_ls.lua">avalonia_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for Avalonia -->
    </p>
    <!-- VERIFY: install command for Avalonia -->
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/awk/awk.svg"
           alt="awk" width="60" height="60" title="Awk" />
    </div>
    <strong>Awk</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/awk_ls.lua">awk_ls</a>
      </li>
    </ul>
         <p>
      <a href="https://github.com/Beaglefoot/awk-language-server/">Awk LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g awk-language-server@latest
```

</div>
  </blockquote>
</details>
    <details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/azure/azure.svg"
           alt="azure" width="60" height="60" title="Azure" />
    </div>
    <strong>Azure Pipelines</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/azurepipelines_ls.lua">azurepipelines_ls</a>
      </li>
    </ul>
       <p>
      <a href="https://www.npmjs.com/package/azure-pipelines-language-service/">Azure Pipelines LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g azure-pipelines-language-server@latest
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>B</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/b_ls.lua">b_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for B -->
    </p>
    <!-- VERIFY: install command for B -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Basics</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/basics_ls.lua">basics_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/antonk52/basics-language-server">Basics LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g basics-language-server
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Bazel</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/bzl_ls.lua">bzl_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for Bazel -->
    </p>
    <!-- VERIFY: install command for Bazel -->
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/bazel/bazel.svg"
           alt="bazel" width="60" height="60" title="Bazel" />
    </div>
    <strong>Bazelrc</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/bazelrc_ls.lua">bazelrc_ls</a>
      </li>
 </ul>
          <p>
      <a href="https://www.npmjs.com/package/azure-pipelines-language-service/">Bazelrc LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g git+https://github.com/salesforce-misc/bazelrc-lsp.git
```

</div>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/beancount/beancount.svg"
           alt="beancount" width="60" height="60" title="Beancount" />
    </div>
    <strong>Beancount</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/beancount_ls.lua">beancount_ls</a>
      </li>
            <p>
      <a href="https://github.com/polarmutex/beancount-language-server#installation">Beancount LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install beancount-language-server
```

OR

```bash
pip install beancount
```

```
```

   </div>
  </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/bicep/bicep.svg"
           alt="bicep" width="60" height="60" title="Bicep" />
    </div>
    <strong>Bicep</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/bicep_ls.lua">bicep_ls</a>
      </li>
           <p>
      <a href="https://github.com/azure/bicep">Bicep LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
: "${XDG_DATA_HOME:=$HOME/.local/share}"

(
  cd "$(mktemp -d)" \
  && curl -fLO https://github.com/Azure/bicep/releases/latest/download/bicep-langserver.zip \
  && rm -rf "$XDG_DATA_HOME/bicep-langserver" \
  && unzip -d "$XDG_DATA_HOME/bicep-langserver" bicep-langserver.zip
)
```

   </div>
  </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/bitbake/bitbake.svg"
           alt="bitbake" width="60" height="60" title="Bitbake" />
    </div>
    <strong>Bitbake</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/bitbake_ls.lua">bitbake_ls</a>
      </li>
        </ul>
       <p>
      <a href="https://github.com/Freed-Wu/bitbake-language-server">BitBake LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install bitbake-language-server
```

OR

```bash
uv tool install bitbake-language-server
```

</div>
  </blockquote>
</details>
<details>
    <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/blueprint/blueprint.svg"
           alt="blueprint" width="60" height="60" title="Blueprint" />
    </div>
    <strong>Blueprint</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/blueprint_ls.lua">blueprint_ls</a>
      </li>
    </ul>
        <p>
      <a href="https://gnome.pages.gitlab.gnome.org/blueprint-compiler/index.html">BluePrint Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
git clone https://gitlab.gnome.org/GNOME/blueprint-compiler --recursive \
&& cd blueprint-compiler && git fetch --all && git submodule update --init --recursive \
meson _build && ninja -C _build install
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/bqn/bqn.svg"
           alt="bqn" width="60" height="60" title="BQN" />
    </div>
    <strong>BQN</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/bq_ls.lua">bq_ls</a>
      </li>
      <p>
      <a href="https://github.com/kitagry/bqls/">BigQuery LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/kitagry/bqls@latest
```

</div>
  </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/bsc/bsc.svg"
           alt="brighterscript" width="60" height="60" title="BrighterScript" />
    </div>
    <strong>BrighterScript</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/bsc_ls.lua">bsc_ls</a>
      </li>
    </ul>
         <p>
      <a href="https://github.com/RokuCommunity/brighterscript">BrighterScript Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g brighterscript@latest
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/brioche/brioche.svg"
           alt="brioche" width="60" height="60" title="Brioche" />
    </div>
    <strong>Brioche</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
        <li>
          <a href="https://github.com/qompassai/diver/blob/main/lsp/brioche_ls.lua">brioche_ls</a>
      </li>
                <p>
      <a href="https://brioche.dev/">Brioche Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
curl --proto '=https' --tlsv1.2 -sSfL 'https://brioche.dev/install.sh' | sh
```

</div>
</ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/buck2/buck2.svg"
           alt="Buck2" width="60" height="60" title="Buck2" />
    </div>
    <strong>Buck2</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/buck2_ls.lua">buck2_ls</a>
      </li>
    </ul>
         <p>
      <a href="https://buck2.build/docs/users/commands/lsp/#buck2-lsp">Buck2 LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
rustup install nightly-2025-08-01 && cargo +nightly-2025-08-01 install --git https://github.com/facebook/buck2.git buck2
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/c3/c3.svg"
           alt="c3" width="60" height="60" title="C3" />
    </div>
    <strong>C3</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/c3_ls.lua">c3_ls</a>
      </li>
       <p>
      <a href="https://github.com/pherrymason/c3-lsp/wiki/Integration-with-editors">C3 LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
git clone https://github.com/c3lang/c3-lsp.git --recursive \
cd c3-lsp && git fetch --all && git submodule update --init --recursive \
./scripts/build_linux.sh  \
mv server/bin/c3lsp ~/.local/bin
```

</div>
</ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/cairo/cairo.svg"
           alt="cairo" width="60" height="60" title="Cairo" />
    </div>
    <strong>Cairo</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
          <a href="https://github.com/qompassai/diver/blob/main/lsp/cairo_ls.lua">cairo_ls</a>
      </li>
     <p>
      <a href="https://github.com/starkware-libs/cairo/tree/main/crates/cairo-lang-language-server">Cairo LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
curl --proto '=https' --tlsv1.2 -sSf https://sh.starkup.dev | sh
```

OR

```bash
 cargo install --git https://github.com/software-mansion/scarb scarb
```

</div>
  </ul>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>ccls</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/cc_ls.lua">cc_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/MaskRay/ccls">ccls LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
paru -S ccls
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/chapel/chapel.svg"
           alt="chapel" width="60" height="60" title="Chapel" />
    </div>
    <strong>Chapel</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/chpl_ls.lua">chpl_ls</a>
      </li>
      <p>
      <a href="https://chapel-lang.org/docs/usingchapel/editor-support.html">Chapel LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
export CHPL_PREFIX="$XDG_DATA_HOME/chapel"
git clone https://github.com/chapel-lang/chapel.git "$CHPL_PREFIX-src"
cd "$CHPL_PREFIX-src"
./configure --prefix="$CHPL_PREFIX"
share/chapel/x.yz
make -j$(nproc)
make install
share/chapel/x.yz
export CHPL_HOME="$CHPL_PREFIX/share/chapel/$(ls "$CHPL_PREFIX/share/chapel")"
export PATH="$CHPL_HOME/bin:$PATH"
cd "$CHPL_HOME"
make chpl-language-server
```

</div>
  </ul>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>clangd</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/clangd_ls.lua">clangd_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://clangd.llvm.org">clangd LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
paru -S clangd
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>ClangIR</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/cir_ls.lua">cir_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://llvm.github.io/clangir">ClangIR LSP Reference</a>
    </p>
    <!-- VERIFY: install command for ClangIR -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>ClangIR (clir)</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/clir_ls.lua">clir_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for ClangIR (clir) -->
    </p>
    <!-- VERIFY: install command for ClangIR (clir) -->
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/clarinet/clarinet.svg"
           alt="clarinet" width="60" height="60" title="Clarinet" />
    </div>
    <strong>Clarinet</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/clarinet_ls.lua">clarinet_ls</a>
      </li>
    </ul>
         <p>
      <a href="https://github.com/hirosystems/clarinet">Clarinet Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/stx-labs/clarinet clarinet-cli
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/clojure/clojure.svg"
           alt="clojure" width="60" height="60" title="Clojure" />
    </div>
    <strong>Clojure</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/clojure_ls.lua">clojure_ls</a>
      </li>
    </ul>
         <p>
      <a href="https://clojure-lsp.io/">Clojure LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
export CLOJURE_LSP_DIR="$XDG_DATA_HOME/clojure-lsp"
mkdir -p "$CLOJURE_LSP_DIR"
curl -O https://raw.githubusercontent.com/clojure-lsp/clojure-lsp/master/install
chmod a+x install
./install --version nightly --dir "$CLOJURE_LSP_DIR"
mkdir -p "$HOME/.local/bin"
ln -s "$CLOJURE_LSP_DIR/bin/clojure-lsp" "$HOME/.local/bin/clojure-lsp"
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/cmake/cmake.svg"
           alt="cmake" width="60" height="60" title="CMake" />
    </div>
    <strong>CMake</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
          <a href="https://github.com/qompassai/diver/blob/main/lsp/cmake_ls.lua">cmake_ls</a>
           <p>
      <a href="https://github.com/regen100/cmake-language-server">CMake LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install cmake-language-server
```

OR

```bash
uv tool install cmake-language-server
```

  </div>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/neocmake_ls.lua">neocmake_ls</a>
              <p>
      <a href="https://github.com/neocmakelsp/neocmakelsp">NeoCmake LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
 cargo install neocmakelsp --git https://github.com/neocmakelsp/neocmakelsp
```

</div>
    </ul>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>CodeQL</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/codeql_ls.lua">codeql_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/github/codeql">CodeQL LSP Reference</a>
    </p>
    <!-- VERIFY: install command for CodeQL -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Contextive</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/contextive_ls.lua">contextive_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/dev-cycles/contextive">Contextive LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Contextive -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
dotnet tool install -g Contextive.LanguageServer
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Coq</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/coq_ls.lua">coq_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/ejgallego/coq-lsp">Coq LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
opam install coq-lsp
```

</div>
  </blockquote>
</details>
          <details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/cds/cds.svg"
           alt="cds" width="60" height="60" title="CDS" />
    </div>
    <strong>Core Data Services (CDS)</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
          <a href="https://github.com/qompassai/diver/blob/main/lsp/cds_ls.lua">cds_ls</a>
      <p>
      <a href="https://cap.cloud.sap/docs/tools/cds-editors#cds-editor">CDS LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g @sap/cds-lsp@latest
```

</div>
    </ul>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>CQL</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/cql_ls.lua">cql_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/Akzestia/cqlls">CQL LSP Reference</a>
    </p>
    <!-- VERIFY: install command for CQL -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install cqlls
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Crates</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/crates_ls.lua">crates_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for Crates -->
    </p>
    <!-- VERIFY: install command for Crates -->
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/crystal/crystal.svg"
           alt="crystal" width="60" height="60" title="Crystal" />
    </div>
    <strong>Crystal</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
          <a href="https://github.com/qompassai/diver/blob/main/lsp/crystalline_ls.lua">crystalline_ls</a>
      <p>
      <a href="https://github.com/elbywan/crystalline">Crystalline LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
git clone https://github.com/elbywan/crystalline --recursive && cd crystalline \
shards install && mkdir bin \
crystal build ./src/crystalline.cr  -o ./bin/crystalline --release --no-debug --progress -Dpreview_mt
```

</div>
    </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/cobol/cobol.svg"
           alt="cobol" width="60" height="60" title="Cobol" />
    </div>
    <strong>Cobol</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/cobol_ls.lua">cobol_ls</a>
      </li>
    </ul>
         <p>
      <a href="https://github.com/eclipse-che4z/che-che4z-lsp-for-cobol">Cobol LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}" && \
mkdir -p "$XDG_DATA_HOME/cobol-lsp" && \
git clone https://github.com/eclipse-che4z/che-che4z-lsp-for-cobol.git --recursive && \
cd che-che4z-lsp-for-cobol && \
./BUILD.sh && \
cp clients/cobol-lsp-vscode-extension/jar/server.jar "$XDG_DATA_HOME/cobol-lsp/server.jar" && \
mkdir -p "$HOME/.local/bin" && \
cat > "$HOME/.local/bin/cobol-language-support" <<'EOF'
#!/usr/bin/env bash
XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
exec java -jar "$XDG_DATA_HOME/cobol-lsp/server.jar" "$@"
EOF
chmod +x "$HOME/.local/bin/cobol-language-support"
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/css/tailwind.svg"
           alt="css" width="60" height="60" title="CSS" />
    </div>
    <strong>CSS</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
         <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/css_ls.lua">css_ls</a>
      </li>
           <p>
      <a href="https://github.com/hrsh7th/vscode-langservers-extracted">CSS LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g vscode-langservers-extracted@latest
```

</div>
    </ul>
      <ul>
      <li><a href="https://github.com/qompassai/diver/blob/main/lsp/cssmodule_ls.lua">cssmodule_ls</a>
        </li></ul>
        <p>
      <a href="https://github.com/antonk52/cssmodules-language-server">CSS Module LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g cssmodules-language-server@latest
```

</div>
      <ul>
      <li>
          <a href="https://github.com/qompassai/diver/blob/main/lsp/tailwindcss_ls.lua">tailwindcss_ls</a>
      </li>
         <p>
      <a href="https://github.com/tailwindlabs/tailwindcss-intellisense">Tailwind CSS LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g @tailwindcss/language-server@latest
```

</div>
    </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/csharp/csharp.svg"
           alt="csharp" width="60" height="60" title="C#" />
    </div>
    <strong>C#</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
          <a href="https://github.com/qompassai/diver/blob/main/lsp/csharp_ls.lua">csharp_ls</a>
      </li>
           <p>
      <a href="https://github.com/razzmatazz/csharp-language-server">C# LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
dotnet tool install --global csharp-ls
```

</div>
          </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/codebook/codebook.svg"
           alt="composition" width="60" height="60" title="Composition" />
    </div>
    <strong>Composition</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
          <a href="https://github.com/qompassai/diver/blob/main/lsp/codebook_ls.lua">codebook_ls</a>
      </li>
       <p>
      <a href="https://github.com/blopker/codebook">CodeBook LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/blopker/codebook codebook-lsp
```

</div>
      <li>
          <a href="https://github.com/qompassai/diver/blob/main/lsp/harper_ls.lua">harper_ls</a>
      </li>
          <p>
      <a href="https://writewithharper.com/docs/about">Harper LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/automattic/harper harper-ls
```

</div>
         <li>
          <a href="https://github.com/qompassai/diver/blob/main/lsp/prosemd_ls.lua">prosemd_ls</a>
      </li>
             <p>
      <a href="https://github.com/kitten/prosemd-lsp">ProseMD LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/kitten/prosemd-lsp
```

</div>
     <li>
          <a href="https://github.com/qompassai/diver/blob/main/lsp/typos_ls.lua">typos_ls</a>
      </li>
             <p>
      <a href="https://github.com/tekumara/typos-lsp">Typos LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/tekumara/typos-lsp
```

</div>
    </ul>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>CSS Variables</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/cssvariable_ls.lua">cssvariable_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for CSS Variables -->
    </p>
    <!-- VERIFY: install command for CSS Variables -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g css-variables-language-server
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>CSSKit</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/csskit_ls.lua">csskit_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/csskit/csskit">CSSKit LSP Reference</a>
    </p>
    <!-- VERIFY: install command for CSSKit -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g csskit
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>CTags</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ctags_ls.lua">ctags_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/netmute/ctags-lsp">CTags LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install ctags-lsp
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Cucumber</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/cucumber_ls.lua">cucumber_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/cucumber/common">Cucumber LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g @cucumber/language-server
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Custom Elements</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/customelements_ls.lua">customelements_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/Matsuuu/custom-elements-language-server">Custom Elements LSP Reference</a>
      <!-- VERIFY: upstream URL for Custom Elements (unconfirmed) -->
    </p>
    <!-- VERIFY: install command for Custom Elements -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g custom-elements-languageserver
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Cypher</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/cypher_ls.lua">cypher_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for Cypher -->
    </p>
    <!-- VERIFY: install command for Cypher -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g cypher-language-server
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Dafny</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/dafny_ls.lua">dafny_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/dafny-lang/dafny">Dafny LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Dafny -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
paru -S dafny
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Dart</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/dart_ls.lua">dart_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://dart.dev">Dart LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Dart -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>DCM</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/dcm_ls.lua">dcm_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/dart-code-checker/dart-code-metrics">DCM LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
dart pub global activate dcm
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Debputy</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/debputy_ls.lua">debputy_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://salsa.debian.org/debian/debputy">Debputy LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install debputy
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Dexter</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/dexter_ls.lua">dexter_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/remoteoss/dexter">Dexter LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Dexter -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install dexter
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>diagnostic-languageserver</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/diagnosticls_ls.lua">diagnosticls_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/iamcco/diagnostic-languageserver">diagnostic-languageserver LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g diagnostic-languageserver
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Django</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/dj_ls.lua">dj_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for Django -->
    </p>
    <!-- VERIFY: install command for Django -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Django Template</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/djt_ls.lua">djt_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for Django Template -->
    </p>
    <!-- VERIFY: install command for Django Template -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Docker Language Server</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/dockerx_ls.lua">dockerx_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/docker/docker-language-server">Docker LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Docker -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/docker/docker-language-server@latest
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>dprint</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/dprint_ls.lua">dprint_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/dprint/dprint">dprint LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install dprint
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Earthly</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/earthly_ls.lua">earthly_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/earthly/earthly">Earthly LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
paru -S earthly
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Ecsact</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ecsact_ls.lua">ecsact_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/ecsact-dev/ecsact">Ecsact LSP Reference</a>
      <!-- VERIFY: upstream URL for Ecsact (unconfirmed) -->
    </p>
    <!-- VERIFY: install command for Ecsact -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>efm-langserver</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/efm_ls.lua">efm_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/mattn/efm-langserver">efm-langserver LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/mattn/efm-langserver@latest
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>ELP</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/elp_ls.lua">elp_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/WhatsApp/erlang-language-platform">ELP LSP Reference</a>
    </p>
    <!-- VERIFY: install command for ELP -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Ember</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ember_ls.lua">ember_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/ember-tooling/ember-language-server">Ember LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Ember -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g ember-language-server
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Emmet</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/emmet_ls.lua">emmet_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/olrtg/emmet-language-server">Emmet LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g @olrtg/emmet-language-server
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Erg</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/erg_ls.lua">erg_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/erg-lang/erg">Erg LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Erg -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install erg
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Esbonio</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/esbonio_ls.lua">esbonio_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/swyddfa/esbonio">Esbonio LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install esbonio
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>F# Language Server</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/fsharp_ls.lua">fsharp_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/ionide/FsAutoComplete">F# LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
dotnet tool install -g fsautocomplete
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Facility</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/facility_ls.lua">facility_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/FacilityApi/FacilityLanguageServer">Facility LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Facility -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
dotnet tool install -g Facility.LanguageServer
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Fallow</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/fallow_ls.lua">fallow_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for Fallow -->
    </p>
    <!-- VERIFY: install command for Fallow -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Flow</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/flow_ls.lua">flow_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/facebook/flow">Flow LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g flow-bin
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Flux</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/flux_ls.lua">flux_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/influxdata/flux-lsp">Flux LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Flux -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install flux-lsp
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>fortls</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/fort_ls.lua">fort_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://fortls.fortran-lang.org">fortls LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install fortls
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Futhark</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/futhark_ls.lua">futhark_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/diku-dk/futhark">Futhark LSP Reference</a>
      <!-- VERIFY: upstream URL for Futhark (unconfirmed) -->
    </p>
    <!-- VERIFY: install command for Futhark -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>ghcide</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ghcide_ls.lua">ghcide_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/digital-asset/ghcide">ghcide LSP Reference</a>
    </p>
    <!-- VERIFY: install command for ghcide -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
ghcup install ghcide
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>GHDL</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ghdl_ls.lua">ghdl_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/ghdl/ghdl">GHDL LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install pyGHDL
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Ginko</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ginko_ls.lua">ginko_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for Ginko -->
    </p>
    <!-- VERIFY: install command for Ginko -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>GitLab Duo</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/gitlabduo_ls.lua">gitlabduo_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://gitlab.com/gitlab-org/editor-extensions/gitlab-lsp">GitLab Duo LSP Reference</a>
      <!-- VERIFY: upstream URL for GitLab Duo (unconfirmed) -->
    </p>
    <!-- VERIFY: install command for GitLab Duo -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g @gitlab-org/gitlab-lsp
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Glasgow</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/glasgow_ls.lua">glasgow_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/nolanderc/glasgow">Glasgow LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Glasgow -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Glint</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/glint_ls.lua">glint_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/typed-ember/glint">Glint LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Glint -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g @glint/core
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>GN</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/gn_ls.lua">gn_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for GN -->
    </p>
    <!-- VERIFY: install command for GN -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Grain</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/grain_ls.lua">grain_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/grain-lang/grain">Grain LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Grain -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
# Download a release binary from
# https://github.com/grain-lang/grain/releases
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Hack</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/hhvm_ls.lua">hhvm_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://hhvm.com">Hack LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Hack -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
paru -S hhvm
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Haskell</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/h_ls.lua">h_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/haskell/haskell-language-server">Haskell LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
ghcup install hls
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Haxe</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/haxe_ls.lua">haxe_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/vshaxe/haxe-language-server">Haxe LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Haxe -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g haxe-language-server
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>HDL Checker</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/hdlchecker_ls.lua">hdlchecker_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/suoto/hdl_checker">HDL Checker LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install hdl-checker
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>HIE</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/hie_ls.lua">hie_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/haskell/haskell-ide-engine">HIE LSP Reference</a>
    </p>
    <!-- VERIFY: install command for HIE -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>HLASM</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/hlasm_ls.lua">hlasm_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/eclipse-che4z/che-che4z-lsp-for-hlasm">HLASM LSP Reference</a>
      <!-- VERIFY: upstream URL for HLASM (unconfirmed) -->
    </p>
    <!-- VERIFY: install command for HLASM -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g hlasm-language-server
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Home Assistant</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/homeassist_ls.lua">homeassist_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/keesschollaart81/vscode-home-assistant">Home Assistant LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Home Assistant -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g vscode-home-assistant
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>HTMLHint</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/htmlhint_ls.lua">htmlhint_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/htmlhint/HTMLHint">HTMLHint LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g htmlhint
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>htmx</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/htmx_ls.lua">htmx_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://htmx.org">htmx LSP Reference</a>
    </p>
    <!-- VERIFY: install command for htmx -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install htmx-lsp
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Jedi</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/jedi_ls.lua">jedi_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/pappasam/jedi-language-server">Jedi LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install jedi-language-server
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>JETLS</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/jet_ls.lua">jet_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/aviatesk/JETLS.jl">JETLS LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
julia -e 'using Pkg; Pkg.Apps.add(; url="https://github.com/aviatesk/JETLS.jl", rev="release")'
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>KCL</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/kcl_ls.lua">kcl_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/kcl-lang/kcl">KCL LSP Reference</a>
    </p>
    <!-- VERIFY: install command for KCL -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Kconfig</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/kconfig_ls.lua">kconfig_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for Kconfig -->
    </p>
    <!-- VERIFY: install command for Kconfig -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Koka</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/koka_ls.lua">koka_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/koka-lang/koka">Koka LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Koka -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Kulala</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/kulala_ls.lua">kulala_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/mistweaverco/kulala-ls">Kulala LSP Reference</a>
      <!-- VERIFY: upstream URL for Kulala (unconfirmed) -->
    </p>
    <!-- VERIFY: install command for Kulala -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install kulala-ls
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Lark</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/larkparse_ls.lua">larkparse_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/lark-parser/lark">Lark LSP Reference</a>
      <!-- VERIFY: upstream URL for Lark (unconfirmed) -->
    </p>
    <!-- VERIFY: install command for Lark -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Lean</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/lean_ls.lua">lean_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://lean-lang.org">Lean LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Lean -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
elan toolchain install stable
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Lelwel</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/lelwel_ls.lua">lelwel_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/0x2a-42/lelwel">Lelwel LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install lelwel
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>LTEX</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ltex_ls.lua">ltex_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/valentjn/ltex-ls">LTEX LSP Reference</a>
    </p>
    <!-- VERIFY: install command for LTEX -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
paru -S ltex-ls-bin
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Millet</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/millet_ls.lua">millet_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/azdavis/millet">Millet LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Millet -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install millet
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Mint</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/mint_ls.lua">mint_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://www.mint-lang.com">Mint LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Mint -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>MM0</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/mm0_ls.lua">mm0_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/digama0/mm0">MM0 LSP Reference</a>
    </p>
    <!-- VERIFY: install command for MM0 -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install mm0-rs
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Motoko</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/motoko_ls.lua">motoko_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/dfinity/vscode-motoko">Motoko LSP Reference</a>
      <!-- VERIFY: upstream URL for Motoko (unconfirmed) -->
    </p>
    <!-- VERIFY: install command for Motoko -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g motoko-lsp
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Move Analyzer</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/moveana_ls.lua">moveana_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/move-language/move">Move Analyzer LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install move-analyzer
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>MSBuild</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/msbuildptoo_ls.lua">msbuildptoo_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for MSBuild -->
    </p>
    <!-- VERIFY: install command for MSBuild -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Mutt</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/mutt_ls.lua">mutt_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for Mutt -->
    </p>
    <!-- VERIFY: install command for Mutt -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Next LS</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/next_ls.lua">next_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/elixir-tools/next-ls">Next LS LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Next LS -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
# Download a release binary from
# https://github.com/elixir-tools/next-ls/releases
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Nextflow</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/nextflow_ls.lua">nextflow_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/nextflow-io/language-server">Nextflow LSP Reference</a>
      <!-- VERIFY: upstream URL for Nextflow (unconfirmed) -->
    </p>
    <!-- VERIFY: install command for Nextflow -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
# Download nextflow-language-server-all.jar from
# https://github.com/nextflow-io/language-server/releases
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Nomad</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/nomad_ls.lua">nomad_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/juliosueiras/nomad-lsp">Nomad LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Nomad -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/juliosueiras/nomad-lsp@latest
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>NTT</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ntt_ls.lua">ntt_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/nokia/ntt">NTT LSP Reference</a>
    </p>
    <!-- VERIFY: install command for NTT -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/nokia/ntt@latest
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>nxls</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/nx_ls.lua">nx_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for nxls -->
    </p>
    <!-- VERIFY: install command for nxls -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>OpenCL</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/opencl_ls.lua">opencl_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/Galarius/opencl-language-server">OpenCL LSP Reference</a>
    </p>
    <!-- VERIFY: install command for OpenCL -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g opencl-language-server
```

</div>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/opentofu/opentofu.svg"
           alt="opentofu" width="60" height="60" title="OpenTofu" />
    </div>
    <strong>OpenTofu</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/tofu_ls.lua">tofu_ls</a>
      </li>
         </ul>
        <p>
      <a href="https://github.com/opentofu/tofu-ls">OpenTofu LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/opentofu/tofu-ls@latest
```

</div>
  </blockquote>
</details>
<details>
   <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/deno/deno.svg"
           alt="deno" width="60" height="60" title="Deno" />
    </div>
    <strong>Deno</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/deno_ls.lua">deno_ls</a>
      </li>
    </ul>
  </blockquote>
</details>
<details>
    <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/docker/docker.svg"
           alt="docker" width="60" height="60" title="Docker" />
    </div>
    <strong>Docker</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
          <a href="https://github.com/qompassai/diver/blob/main/lsp/docker_ls.lua">docker_ls</a>
      </li>
                   <p>
      <a href="https://github.com/rcjsuen/dockerfile-language-server-nodejs">Docker LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g dockerfile-language-server-nodejs@latest
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/dockercompose_ls.lua">dockercompose_ls</a>
      </li>
              <p>
      <a href="https://github.com/nikeee/dot-language-server">Docker Compose LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g @microsoft/compose-language-service@latest
```

</div>
          </ul>
  </blockquote>
</details>
<details>
   <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/graphviz/graphviz.svg"
           alt="dot" width="60" height="60" title="Dot" />
    </div>
    <strong>Dot</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/dot_ls.lua">dot_ls</a>
      </li>
             <p>
      <a href="https://github.com/nikeee/dot-language-server">Dot LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g dot-language-server@latest
```

</div>
    </ul>
  </blockquote>
</details>
<details>
   <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/dotnet/dotnet.svg"
           alt="dotnet" width="60" height="60" title="DotNET" />
    </div>
    <strong>DotNET</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/omnisharp_ls.lua">omnisharp_ls</a>
      </li>
                 <p>
      <a href=" https://github.com/omnisharp/omnisharp-roslyn
">Omnisharp LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
OMNI_RID="${OMNI_RID:-linux-x64}"
OMNI_VERSION="$(
  curl -fsSLI -o /dev/null -w '%{url_effective}' \
    https://github.com/OmniSharp/omnisharp-roslyn/releases/latest |
  sed 's#.*/##'
)"
OMNI_DIR="$OMNI_ROOT/$OMNI_VERSION-$OMNI_RID"
mkdir -p "$XDG_DATA_HOME/dotnet/omnisharp"
cd "$OMNI_DIR"
ARCHIVE_NAME="omnisharp-$OMNI_RID.tar.gz"
ARCHIVE_URL="https://github.com/OmniSharp/omnisharp-roslyn/releases/download/$OMNI_VERSION/$ARCHIVE_NAME"
curl -fL "$ARCHIVE_URL" -o "$ARCHIVE_NAME"
tar -xzf "$ARCHIVE_NAME"
rm "$ARCHIVE_NAME"
[ -f run ] && chmod +x run
[ -f OmniSharp ] && chmod +x OmniSharp
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/roslyn_ls.lua">roslyn_ls</a>
      </li>
           <p>
      <a href="https://github.com/dotnet/roslyn">Roslyn LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
curl https://dot.net/v1/dotnet-install.sh -o /tmp/dotnet-install.sh \
chmod +x /tmp/dotnet-install.sh \
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}" \
export DOTNET_ROOT="$XDG_DATA_HOME/dotnet" \
mkdir -p "$DOTNET_ROOT" \
/tmp/dotnet-install.sh --install-dir "$DOTNET_ROOT" --channel current \
export DOTNET_ROOT
export PATH="$DOTNET_ROOT:$PATH"
ROSLYN_LS_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/dotnet/roslyn" \
mkdir -p "$ROSLYN_LS_DIR" \
cd "$ROSLYN_LS_DIR"
nuget install Microsoft.CodeAnalysis.LanguageServer -OutputDirectory "$ROSLYN_LS_DIR"
```

## OR

```bash
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
ROSLYN_LS_DIR="$XDG_DATA_HOME/dotnet/roslyn"
mkdir -p "$ROSLYN_LS_DIR"
cd "$ROSLYN_LS_DIR"
nuget install Microsoft.CodeAnalysis.LanguageServer \
  -OutputDirectory "$ROSLYN_LS_DIR"

```

</div>
</ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/devicetree/devicetree.svg"
           alt="dotnet" width="60" height="60" title="DeviceTree" />
    </div>
    <strong>Device Tree</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
       <a href="https://github.com/qompassai/diver/blob/main/lsp/dts_ls.lua">dts_ls</a>
      </li>
             <p>
      <a href="https://github.com/igor-prusov/dts-lsp">DTS LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/igor-prusov/dts-lsp
```

</div>
</ul>
  </blockquote>
</details>
<details>
    <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/elixir/elixir.svg"
           alt="elixir" width="60" height="60" title="Elixir" />
    </div>
    <strong>Elixir</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/elixir_ls.lua">elixir_ls</a>
      </li>
            <p>
      <a href="https://github.com/elixir-lsp/elixir-ls">Elixir LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
curl https://elixir-lang.org/install.sh -o /tmp/elixir-install.sh
sh /tmp/elixir-install.sh \
  -y \
  --install-dir "${XDG_DATA_HOME:-$HOME/.local/share}/elixir-install"
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/expert_ls.lua">expert_ls</a>
      </li>
      <p>
      <a href="https://github.com/elixir-expert/expert">Expert LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
git clone https://github.com/elixir-expert/expert.git \
  "${XDG_DATA_HOME:-$HOME/.local/share}/expert/src"
cd "${XDG_DATA_HOME:-$HOME/.local/share}/expert/src"
mix deps.get
mix compile
MIX_ENV=prod mix release \
  --path "${XDG_DATA_HOME:-$HOME/.local/share}/expert/release"
```

</div>
    </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/elm/elm.svg"
           alt="elm" width="60" height="60" title="Elm" />
    </div>
    <strong>Elm</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href='https://github.com/qompassai/diver/blob/main/lsp/elm_ls.lua'>elm_ls</a>
      </li>
      <p>
      <a href="https://github.com/elm-tooling/elm-language-server#installation">Elm LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g elm@latest elm-test@latest elm-format@latest elm-review@latest @elm-tooling/elm-language-server@latest
```

</div>
    </ul>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/fstar/fstar.svg"
           alt="f*" width="60" height="60" title="F*" />
    </div>
    <strong>F*</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/fstar_ls.lua">fstar_ls</a>
      </li>
   <p>
      <a href="https://github.com/FStarLang/FStar">F* LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
opam install fstar
```

</div>
</ul>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/fennel/fennel.svg"
           alt="fennel" width="60" height="60" title="Fennel" />
    </div>
    <strong>Fennel</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/fennel_ls.lua">fennel_ls</a>
      </li>
        <p>
      <a href="https://sr.ht/~xerool/fennel-ls/">Fennel LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
luarocks --lua-version=5.1 install fennel-ls
```

</div>
    </ul>
  </blockquote>
</details>
<details>
    <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/fsharp/fsharp.svg"
           alt="f#" width="60" height="60" title="F#" />
    </div>
    <strong>F#</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/fsautocomplete_ls.lua">fsautocomplete_ls</a>
      </li>
                         <p>
      <a href="https://github.com/fsharp/FsAutoComplete">F# AutoComplete LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
dotnet tool install --global fsautocomplete
```

</div>
    </ul>
  </blockquote>
</details>
<details>
    <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/git/git.svg"
           alt="git" width="60" height="60" title="Git" />
    </div>
    <strong>Git</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ghactions_ls.lua">ghactions_ls</a>
      </li>
        <p>
      <a href="https://github.com/lttb/gh-actions-language-server">Github Actions LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add-g gh-actions-language-server@latest @actions/languageserver@latest
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/gitlabci_ls.lua">gitlabci_ls</a>
      </li>
             <p>
      <a href="https://github.com/alesbrelih/gitlab-ci-ls">Gitlab CI LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/alesbrelih/gitlab-ci-ls.git
```

</div>
    </ul>
  </blockquote>
</details>
<details>
    <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/gleam/gleam.svg"
           alt="gleam" width="60" height="60" title="Gleam" />
    </div>
    <strong>Gleam</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/gleam_ls.lua">gleam_ls</a>
      </li>
       <p>
      <a href="https://github.com/gleam-lang/gleam">Gleam LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
XDG_DATA_HOME="${XDG_DATA_HOME:-"$HOME/.local/share"}"
XDG_BIN_HOME="${XDG_BIN_HOME:-"$HOME/.local/bin"}"
mkdir -p "$XDG_DATA_HOME" "$XDG_BIN_HOME"
cd "$XDG_DATA_HOME"
git clone https://github.com/gleam-lang/gleam.git --branch "$THE_LATEST_VERSION"
cd gleam
export CARGO_HOME="${XDG_DATA_HOME}/cargo"
mkdir -p "$CARGO_HOME"
make install PREFIX="$HOME/.local"
```

</div>
    </ul>
  </blockquote>
</details>
   <details>
    <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/opengl/opengl.svg"
           alt="GLSL" width="60" height="60" title="GLSL" />
    </div>
    <strong>GLSL</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/glslana_ls.lua">glslana_ls</a>
      </li>
            <p>
      <a href="https://github.com/nolanderc/glsl_analyzer">GLSL Analyzer LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
XDG_DATA_HOME="${XDG_DATA_HOME:-"$HOME/.local/share"}"
XDG_BIN_HOME="${XDG_BIN_HOME:-"$HOME/.local/bin"}"
mkdir -p "$XDG_DATA_HOME" "$XDG_BIN_HOME"
export ZVM_INSTALL="$XDG_DATA_HOME/zvm"
export PATH="$ZVM_INSTALL/bin:$PATH"
zvm upgrade
zvm install 0.14.0
cd "$XDG_DATA_HOME"
git clone https://github.com/nolanderc/glsl_analyzer.git --recursive
cd glsl_analyzer
zvm run 0.14.0 build install -Doptimize=ReleaseSafe --prefix "$HOME/.local"
```

</div>
    </ul>
  </blockquote>
</details>
<details>
     <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/go/go.svg"
           alt="go" width="60" height="60" title="Go" />
    </div>
    <strong>Go</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/golangcilint_ls.lua">golangcilint_ls</a>
      </li>
            <p>
      <a href="https://github.com/nametake/golangci-lint-langserver">Golang CI Lint LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/golangci/golangci-lint/cmd/golangci-lint@latest && go install github.com/nametake/golangci-lint-langserver@latest
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/gop_ls.lua">gop_ls</a>
      </li>
       <p>
      <a href="https://github.com/golang/tools/tree/master/gopls">GoPls LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install golang.org/x/tools/gopls@latest
```

</div>
    </ul>
  </blockquote>
</details>
<details>
   <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/godot/godot.svg"
           alt="godot" width="60" height="60" title="Godot" />
    </div>
    <strong>Godot</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/gdscript_ls.lua">gdscript_ls</a>
      </li>
            <p>
      <a href="https://github.com/godotengine/godot">Gdscript LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
XDG_DATA_HOME="${XDG_DATA_HOME:-"$HOME/.local/share"}"
XDG_BIN_HOME="${XDG_BIN_HOME:-"$HOME/.local/bin"}"
mkdir -p "$XDG_DATA_HOME/godot" "$XDG_BIN_HOME"
cd "$XDG_DATA_HOME/godot"
curl -L "https://downloads.godotengine.org/?version=4.5.1&flavor=stable&slug=linux.x86_64.zip&platform=linux.64" \
  -o godot-4.5.1-linux.x86_64.zip
unzip godot-4.5.1-linux.x86_64.zip
rm godot-4.5.1-linux.x86_64.zip
chmod +x Godot_v4.5.1-stable_linux.x86_64
mv Godot_v4.5.1-stable_linux.x86_64 godot
cat > "$XDG_BIN_HOME/godot" <<'EOF'
#!/usr/bin/env bash
XDG_DATA_HOME="${XDG_DATA_HOME:-"$HOME/.local/share"}"
exec "$XDG_DATA_HOME/godot/godot" --single-window "$@"
EOF
chmod +x "$XDG_BIN_HOME/godot"
mkdir -p "$HOME/.local/share/applications"
cat > "$HOME/.local/share/applications/godot.desktop" <<EOF
[Desktop Entry]
Name=Godot
Exec=$XDG_BIN_HOME/godot
Terminal=false
Type=Application
Icon=$XDG_DATA_HOME/godot/icon.png
Categories=Development;Game;
EOF
update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/gdshader_ls.lua">gdshader_ls</a>
      </li>
        <p>
      <a href="https://github.com/GodOfAvacyn/gdshader-lsp">Gdscript LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/GodOfAvacyn/gdshader-lsp && luarocks --lua-version=5.1 install tree-sitter-gdshader
```

</div>
    </ul>
  </blockquote>
</details>
<details>
   <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/graphql/graphql.svg"
           alt="graphql" width="60" height="60" title="GraphQL" />
    </div>
    <strong>GraphQL</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/graphql_ls.lua">graphql_ls</a>
      </li>
        <p>
      <a href="https://github.com/graphql/graphiql/tree/main/packages/graphql-language-service-cli">Graphql LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g graphql-language-service-cli@latest graphql@latest
```

</div>
    </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/groovy/groovy.svg"
           alt="groovy" width="60" height="60" title="Groovy" />
    </div>
    <strong>Groovy</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/groovy_ls.lua">groovy_ls</a>
      </li>
          <p>
      <a href="https://github.com/prominic/groovy-language-server">Groovy LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
git clone https://github.com/GroovyLanguageServer/groovy-language-server.git --recursive
cd groovy-language-server
./gradlew build
XDG_DATA_HOME="${XDG_DATA_HOME:-"$HOME/.local/share"}"
XDG_BIN_HOME="${XDG_BIN_HOME:-"$HOME/.local/bin"}"
mkdir -p "$XDG_DATA_HOME/groovy-language-server" "$XDG_BIN_HOME"
cp build/libs/groovy-language-server-all.jar \
   "$XDG_DATA_HOME/groovy-language-server/groovy-language-server-all.jar"
```

</div>
    </ul>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/helm/helm.svg"
           alt="helm" width="60" height="60" title="Helm" />
    </div>
    <strong>Helm</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/helm_ls.lua">helm_ls</a>
      </li>
           <p>
      <a href="https://pkg.go.dev/github.com/mrjosh/helm-ls">Helm LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
OS=linux
ARCH=amd64
XDG_BIN_HOME="${XDG_BIN_HOME:-"$HOME/.local/bin"}"
mkdir -p "$XDG_BIN_HOME"
curl -L "https://github.com/mrjosh/helm-ls/releases/download/master/helm_ls_${OS}_${ARCH}" \
  --output "${XDG_BIN_HOME}/helm_ls"
chmod +x "${XDG_BIN_HOME}/helm_ls"
```

</div>
    </ul>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/html/html.svg"
           alt="html width="60" height="60" title="HTML" />
    </div>
    <strong>HTML</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
        <ul>
    <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/html_ls.lua">html_ls</a>
     </li>
           <p>
      <a href="https://github.com/hrsh7th/vscode-langservers-extracted">HTML LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g vscode-langservers-extracted
```

</div>
  <li>
          <a href="https://github.com/qompassai/diver/blob/main/lsp/vshtml_ls.lua">vshtml_ls</a>
      </li>
                   <p>
      <a href="https://github.com/microsoft/vscode-html-languageservice">HTML Language Service LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g vscode-html-languageservice
```

</div>
 <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/superhtml_ls.lua">superhtml_ls</a>
     </li>
           <p>
      <a href="https://github.com/kristoff-it/superhtml">SuperHTML LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
git clone https://github.com/kristoff-it/superhtml.git --recursive \
cd superhtml \
zig build -Doptimize=ReleaseSafe \
cp zig-out/bin/superhtml ~/.local/bin/
```

</div>
    </ul>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/herb/herb.svg"
           alt="herb" width="60" height="60" title="Herb" />
    </div>
    <strong>Html&EmbeddedRuby(Herb)</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/herb_ls.lua">herb_ls</a>
      </li>
        <p>
      <a href="https://github.com/urbit/hoon-language-server">Herb LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g @herb-tools/language-server@latest
```

</div>
</ul>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/hoon/hoon.svg"
           alt="herb" width="60" height="60" title="Hoon" />
    </div>
    <strong>Hoon</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/hoon_ls.lua">hoon_ls</a>
      </li>
      <p>
      <a href="https://github.com/urbit/hoon-language-server">Hoon LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g @urbit/hoon-language-server@latest
```

</div>
</ul>
  </blockquote>
</details>
    <details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/hydra/hydra.svg"
           alt="hydra" width="60" height="60" title="Hydra" />
    </div>
    <strong>Hydra</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/hydra_ls.lua">hydra_ls</a>
      </li>
    </ul>
               <p>
      <a href="https://github.com/Retsediv/hydra-lsp">Hydra LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install hydra-lsp
```

</div>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/hyprland/hyprland.svg"
           alt="hyprland" width="60" height="60" title="Hyprland" />
    </div>
    <strong>Hyprland</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/hypr_ls.lua">hypr_ls</a>
      </li>
         </ul>
        <p>
      <a href="https://en.gwen.works/hyprls/">Hypr LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/hyprland-community/hyprls/cmd/hyprls@latest
```

</div>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/idris2/idris2.svg"
           alt="idris2" width="60" height="60" title="Idris2" />
    </div>
    <strong>Idris2</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/idris2_ls.lua">idris2_ls</a>
      </li>
         </ul>
        <p>
      <a href="https://github.com/idris-community/idris2-lsp">Idris2 LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
set -euo pipefail
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
export IDRIS2_PREFIX="${IDRIS2_PREFIX:-$XDG_DATA_HOME/idris2}"
REPO_DIR="${REPO_DIR:-$HOME/.GH/idris2-lsp-src}"
mkdir -p "$IDRIS2_PREFIX" "$REPO_DIR"
if [ ! -d "$REPO_DIR/.git" ]; then
  git clone https://github.com/idris-community/idris2-lsp.git "$REPO_DIR"
else
  git -C "$REPO_DIR" pull --ff-only
fi
cd "$REPO_DIR"
git config protocol.https.allow always
git submodule update --init Idris2
cd Idris2
export SCHEME=chez
export IDRIS2_VERSION=0.8.0
make all \
  PREFIX="$IDRIS2_PREFIX" IDRIS2_PREFIX="$IDRIS2_PREFIX"
make install \
  PREFIX="$IDRIS2_PREFIX" IDRIS2_PREFIX="$IDRIS2_PREFIX"
make install-with-src-libs \
  PREFIX="$IDRIS2_PREFIX" IDRIS2_PREFIX="$IDRIS2_PREFIX"
make install-with-src-api  \
  PREFIX="$IDRIS2_PREFIX" IDRIS2_PREFIX="$IDRIS2_PREFIX"
cd "$REPO_DIR"
case ":$PATH:" in
  *":$IDRIS2_PREFIX/bin:"*) ;;
  *) export PATH="$IDRIS2_PREFIX/bin:$PATH" ;;
esac
git submodule update --init LSP-lib
cd LSP-lib
idris2 --install-with-src
cd "$REPO_DIR"
make install PREFIX="$IDRIS2_PREFIX" IDRIS2_PREFIX="$IDRIS2_PREFIX"
echo "idris2 & idris2-lsp installed to $IDRIS2_PREFIX/bin"
echo "Add this to your shell config (e.g. ~/.bashrc, ~/.zshrc):"
echo "    export XDG_DATA_HOME=\"\${XDG_DATA_HOME:-\$HOME/.local/share}\""
echo "    export IDRIS2_PREFIX=\"\${IDRIS2_PREFIX:-\$XDG_DATA_HOME/idris2}\""
echo "    export PATH=\"\$IDRIS2_PREFIX/bin:\$PATH\""
```

</div>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/ink/ink.svg"
           alt="ink!" width="60" height="60" title="Ink!" />
    </div>
    <strong>Ink!</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ink_ls.lua">ink_ls</a>
      </li>
         </ul>
        <p>
      <a href="https://github.com/ink-analyzer/ink-analyzer/tree/master/crates/lsp-server
">Ink! LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/ink-analyzer/ink-analyzer.git
```

</div>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/isabelle/isabelle.svg"
           alt="isabelle" width="60" height="60" title="Isabelle" />
    </div>
    <strong>Isabelle</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/isabelle_ls.lua">isabelle_ls</a>
      </li>
         </ul>
        <p>
      <a href="https://github.com/ThreeFx/isabelle-lsp">Isabelle LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/ThreeFx/isabelle-lsp@latest
```

</div>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/janet/janet.svg"
           alt="janet" width="60" height="60" title="Janet" />
    </div>
    <strong>Janet</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/janet_ls.lua">janet_ls</a>
      </li>
         </ul>
        <p>
      <a href="https://github.com/CFiggers/janet-lsp">Janet LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
# Having janet and jpm already installed
git clone https://github.com/CFiggers/janet-lsp --recursive \
cd janet-lsp \
sudo jpm deps \
sudo jpm build \
sudo jpm install
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://skillicons.dev/icons?i=java" alt="java" width="60" height="60" title="Java" />
    </div>
    <strong>Java</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/java_ls.lua">java_ls</a>
      </li>
        <p>
      <a href="https://github.com/georgewfraser/java-language-server">Java LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
XDG_DATA_HOME="${XDG_DATA_HOME:-"$HOME/.local/share"}"
XDG_BIN_HOME="${XDG_BIN_HOME:-"$HOME/.local/bin"}"
JLS_DIR="${XDG_DATA_HOME}/java-language-server"
BIN_DIR="${XDG_BIN_HOME}"
REPO_URL="https://github.com/georgewfraser/java-language-server.git"
mkdir -p "${JLS_DIR}" "${BIN_DIR}"
if [ ! -d "${JLS_DIR}/.git" ]; then
  git clone "${REPO_URL}" --recursive "${JLS_DIR}"
else
  cd "${JLS_DIR}"
  git pull --ff-only
fi
cd "${JLS_DIR}"
./scripts/download_linux.sh
./scripts/link_linux.sh
mvn package -DskipTests
WRAPPER="${BIN_DIR}/java-language-server"
cat > "${WRAPPER}" <<EOF
#!/usr/bin/env sh
exec "${JLS_DIR}/dist/lang_server_linux.sh" "\$@"
EOF
chmod +x "${WRAPPER}"
if [ -f "${HOME}/.bashrc" ]; then
  if ! grep -q 'XDG_BIN_HOME' "${HOME}/.bashrc"; then
    {
      printf '\n# Add XDG_BIN_HOME to PATH (java-language-server installer)\n'
      printf 'export XDG_BIN_HOME="${XDG_BIN_HOME:-$HOME/.local/bin}"\n'
      printf 'export PATH="$XDG_BIN_HOME:$PATH"\n'
    } >> "${HOME}/.bashrc"
    echo "Updated ~/.bashrc to include XDG_BIN_HOME on PATH."
  fi
fi
FISH_CONFIG_DIR="${HOME}/.config/fish"
mkdir -p "${FISH_CONFIG_DIR}"
FISH_CONFIG="${FISH_CONFIG_DIR}/config.fish"
if [ -f "${FISH_CONFIG}" ]; then
  if ! grep -q 'XDG_BIN_HOME' "${FISH_CONFIG}"; then
    {
      printf '\n# Add XDG_BIN_HOME to PATH (java-language-server installer)\n'
      printf 'set -q XDG_BIN_HOME; or set -Ux XDG_BIN_HOME $HOME/.local/bin\n'
      printf 'set -U fish_user_paths $XDG_BIN_HOME $fish_user_paths\n'
    } >> "${FISH_CONFIG}"
    echo "Updated ${FISH_CONFIG} to include XDG_BIN_HOME on PATH."
  fi
else
  {
    printf '# Add XDG_BIN_HOME to PATH (java-language-server installer)\n'
    printf 'set -q XDG_BIN_HOME; or set -Ux XDG_BIN_HOME $HOME/.local/bin\n'
    printf 'set -U fish_user_paths $XDG_BIN_HOME $fish_user_paths\n'
  } > "${FISH_CONFIG}"
fi
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/jdt_ls.lua">jdt_ls</a>
      </li>
             <p>
      <a href="https://github.com/eclipse-jdtls/eclipse-jdt-language-server">JDT LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
XDG_DATA_HOME="${XDG_DATA_HOME:-"$HOME/.local/share"}"
XDG_BIN_HOME="${XDG_BIN_HOME:-"$HOME/.local/bin"}"
JDTLS_DIR="${XDG_DATA_HOME}/jdtls"
BIN_DIR="${XDG_BIN_HOME}"
JDTLS_URL="http://download.eclipse.org/jdtls/snapshots/jdt-language-server-latest.tar.gz"  # [1][web:48][web:51]
mkdir -p "${JDTLS_DIR}" "${BIN_DIR}"
TMP_TAR="$(mktemp /tmp/jdtls.XXXXXX.tar.gz)"
curl -sSfL "${JDTLS_URL}" -o "${TMP_TAR}"
rm -rf "${JDTLS_DIR:?}"/*
tar -xzf "${TMP_TAR}" -C "${JDTLS_DIR}"
rm -f "${TMP_TAR}"
LAUNCHER_JAR="$(printf '%s\n' "${JDTLS_DIR}"/plugins/org.eclipse.equinox.launcher_*.jar | head -n1)"
if [ ! -f "${LAUNCHER_JAR}" ]; then
  echo "Could not find Equinox launcher jar in ${JDTLS_DIR}/plugins" >&2
  exit 1
fi
JDTLS_DATA_DIR="${XDG_DATA_HOME}/jdtls-workspaces"
mkdir -p "${JDTLS_DATA_DIR}"
WRAPPER="${BIN_DIR}/jdtls"
cat > "${WRAPPER}" <<EOF
#!/usr/bin/env sh
XDG_DATA_HOME="\${XDG_DATA_HOME:-"\$HOME/.local/share"}"
JDTLS_DIR="${JDTLS_DIR}"
LAUNCHER_JAR="${LAUNCHER_JAR}"
JDTLS_DATA_DIR="\${JDTLS_DATA_DIR:-"${JDTLS_DATA_DIR}"}"
JAVA_BIN="\${JAVA_BIN:-java}"
exec "\$JAVA_BIN" \\
  -Declipse.application=org.eclipse.jdt.ls.core.id1 \\
  -Dosgi.bundles.defaultStartLevel=4 \\
  -Declipse.product=org.eclipse.jdt.ls.core.product \\
  -Dlog.protocol=true \\
  -Dlog.level=ALL \\
  -Xms1G \\
  -Xmx2G \\
  --add-modules=ALL-SYSTEM \\
  --add-opens java.base/java.util=ALL-UNNAMED \\
  --add-opens java.base/java.lang=ALL-UNNAMED \\
  -jar "\$LAUNCHER_JAR" \\
  -configuration "\$JDTLS_DIR/config_linux" \\
  -data "\$JDTLS_DATA_DIR/\${PWD##*/}"
EOF
chmod +x "${WRAPPER}"
if [ -f "${HOME}/.bashrc" ]; then
  if ! grep -q 'XDG_BIN_HOME' "${HOME}/.bashrc"; then
    {
      printf '\n# Add XDG_BIN_HOME to PATH (Eclipse JDT LS installer)\n'
      printf 'export XDG_BIN_HOME="${XDG_BIN_HOME:-$HOME/.local/bin}"\n'
      printf 'export PATH="$XDG_BIN_HOME:$PATH"\n'
    } >> "${HOME}/.bashrc"
  fi
fi
FISH_CONFIG_DIR="${HOME}/.config/fish"
mkdir -p "${FISH_CONFIG_DIR}"
FISH_CONFIG="${FISH_CONFIG_DIR}/config.fish"
if [ -f "${FISH_CONFIG}" ]; then
  if ! grep -q 'XDG_BIN_HOME' "${FISH_CONFIG}"; then
    {
      printf '\n# Add XDG_BIN_HOME to PATH (Eclipse JDT LS installer)\n'
      printf 'set -q XDG_BIN_HOME; or set -Ux XDG_BIN_HOME $HOME/.local/bin\n'
      printf 'set -U fish_user_paths $XDG_BIN_HOME $fish_user_paths\n'
    } >> "${FISH_CONFIG}"
  fi
else
  {
    printf '# Add XDG_BIN_HOME to PATH (Eclipse JDT LS installer)\n'
    printf 'set -q XDG_BIN_HOME; or set -Ux XDG_BIN_HOME $HOME/.local/bin\n'
    printf 'set -U fish_user_paths $XDG_BIN_HOME $fish_user_paths\n'
  } > "${FISH_CONFIG}"
fi
```

</div>
    </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://skillicons.dev/icons?i=js" alt="JavaScript" width="60" height="60" title="JavaScript" />
    </div>
    <strong>JavaScript</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/biome_ls.lua">biome_ls</a>
      </li>
      <p>
      <a href="https://biomejs.dev/">Biome LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -D -E @biomejs/biome@latest
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/eslint_ls.lua">eslint_ls</a>
      </li>
           <p>
      <a href="https://github.com/danielpza/eslint-lsp">Eslint LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -D -E eslint@latest
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/quicklintjs_ls.lua">quicklintjs_ls</a>
      </li>
        <p>
      <a href="https://quick-lint-js.com/">QuickLintJS LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -D -E quick-lint-js@latest
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/markojs_ls.lua">markojs_ls</a>
      </li>
    </ul>
          <p>
      <a href="https://github.com/marko-js/language-server">MarkoJS LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -D -E @marko/language-server@latest
```

</div>
     <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/oxlint_ls.lua">oxlint_ls</a>
      </li>
        <p>
      <a href="https://www.npmjs.com/package/oxlint">Oxlint LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g oxlint@latest
```

</div>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/jimmer/jimmer.svg"
           alt="jimmer" width="60" height="60" title="Jimmer" />
    </div>
    <strong>Jimmer DTO</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/jimmerdto_ls.lua">jimmerdto_ls</a>
      </li>
         </ul>
        <p>
      <a href="https://github.com/Enaium/jimmer-dto-lsp">Jimmer DTO Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
mkdir -p $XDG_DATA_HOME/jimmer-dto-lsp && \
curl -L https://github.com/Enaium/jimmer-dto-lsp/releases/latest/download/server.jar \
  -o ~/.local/share/jimmer-dto-lsp/server.jar
```

</div>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/jinja/jinja.svg"
           alt="jinja" width="60" height="60" title="Jinja" />
    </div>
    <strong>Jinja</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/jinja_ls.lua">jinja_ls</a>
      </li>
       <p>
      <a href="https://github.com/uros-5/jinja-lsp">Jinja LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/uros-5/jinja-lsp jinja-lsp
```

</div>
    </ul>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/jq/jq.svg"
           alt="jq" width="60" height="60" title="JQ" />
    </div>
    <strong>JQ</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/jq_ls.lua">jq_ls</a>
      </li>
        <p>
      <a href="https://github.com/wader/jq-lsp">JQ LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/wader/jq-lsp@latest
```

</div>
    </ul>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/json/json.svg"
           alt="json" width="60" height="60" title="JSON" />
    </div>
    <strong>JSON*</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/json_ls.lua">json_ls</a>
      </li>
                 <p>
      <a href="https://www.npmjs.com/package/vscode-json-languageserver">JSON LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g vscode-json-languageserver@latest
```

\#OR

```bash
npm i vscode-json-languageserver@latest
```

</div>
     <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/jsonld_ls.lua">jsonld_ls</a>
      </li>
           <p>
      <a href="https://github.com/digitalbazaar/jsonld.js">Jsonnet LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g jsonld@latest
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/jsonnet_ls.lua">jsonnet_ls</a>
      </li>
           <p>
      <a href="https://github.com/carlverge/jsonnet-lsp">Jsonnet LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/carlverge/jsonnet-lsp@latest
```

</div>
    </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/julia/julia.svg"
           alt="julia" width="60" height="60" title="Julia" />
    </div>
    <strong>Julia</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/julia_ls.lua">julia_ls</a>
      </li>
    </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/just/just.svg"
           alt="just" width="60" height="60" title="Just" />
    </div>
    <strong>Just</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/just_ls.lua">just_ls</a>
      </li>
         <p>
      <a href="https://github.com/terror/just-lsp">Just LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/terror/just-lsp just-lsp
```

</div>
    </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/kotlin/kotlin.svg"
           alt="kotlin" width="60" height="60" title="Kotlin" />
    </div>
    <strong>Kotlin</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/kotlin_ls.lua">kotlin_ls</a>
      </li>
       <p>
      <a href="https://github.com/fwcd/kotlin-language-server">Kotlin LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
git clone https://github.com/fwcd/kotlin-language-server.git --recursive
cd kotlin-language-server
./gradlew :server:installDist
KLS_DEST="$XDG_DATA_HOME/kotlin/kotlin-language-server"
mkdir -p "$KLS_DEST"
cp -a server/build/install/server/* "$KLS_DEST/"
```

</div>
    </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://skillicons.dev/icons?i=latex" alt="LaTeX" width="60" height="60" title="LaTeX" />
    </div>
    <strong>LaTeX</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
       <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ltexplus_ls.lua">ltexplus_ls</a>
      </li>
      <p>
      <a href="https://github.com/ltex-plus/ltex-ls-plus">Ltex+ LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
XDG_DATA_HOME="${XDG_DATA_HOME:-"$HOME/.local/share"}"
XDG_BIN_HOME="${XDG_BIN_HOME:-"$HOME/.local/bin"}"
LSP_DATA_DIR="${XDG_DATA_HOME}/lsp-ltex-plus"
BIN_DIR="${XDG_BIN_HOME}"
REPO="ltex-plus/ltex-ls-plus"
LATEST_TAG="$(curl -sSfL "https://api.github.com/repos/${REPO}/releases/latest" \
  | grep -Eo '"tag_name":\s*"[^"]+"' \
  | sed -E 's/.*"([^"]+)".*/\1/')"
OS="linux"
ARCH="x64"
ARCHIVE_NAME="ltex-ls-plus-${LATEST_TAG}-${OS}-${ARCH}.tar.gz"
INSTALL_DIR="${LSP_DATA_DIR}/${LATEST_TAG}"
mkdir -p "${LSP_DATA_DIR}" "${BIN_DIR}"
curl -sSfL "https://github.com/${REPO}/releases/download/${LATEST_TAG}/${ARCHIVE_NAME}" \
  -o "/tmp/${ARCHIVE_NAME}"
rm -rf "${INSTALL_DIR}"
mkdir -p "${INSTALL_DIR}"
tar -xzf "/tmp/${ARCHIVE_NAME}" -C "${INSTALL_DIR}"
if [ -x "${INSTALL_DIR}/bin/ltex-ls-plus" ]; then
  TARGET="${INSTALL_DIR}/bin/ltex-ls-plus"
elif [ -x "${INSTALL_DIR}/ltex-ls-plus" ]; then
  TARGET="${INSTALL_DIR}/ltex-ls-plus"
else
  echo "Could not find ltex-ls-plus binary in ${INSTALL_DIR}" >&2
  exit 1
fi
WRAPPER="${BIN_DIR}/ltex-ls-plus"
cat > "${WRAPPER}" <<EOF
#!/usr/bin/env sh
exec "${TARGET}" "\$@"
EOF
chmod +x "${WRAPPER}"
if [ -f "${HOME}/.bashrc" ]; then
  if ! grep -q 'XDG_BIN_HOME' "${HOME}/.bashrc"; then
    {
      printf '\n# Add XDG_BIN_HOME to PATH (Qompass lsp-ltex-plus installer)\n'
      printf 'export XDG_BIN_HOME="${XDG_BIN_HOME:-$HOME/.local/bin}"\n'
      printf 'export PATH="$XDG_BIN_HOME:$PATH"\n'
    } >> "${HOME}/.bashrc"
  fi
fi
FISH_CONFIG_DIR="${HOME}/.config/fish"
mkdir -p "${FISH_CONFIG_DIR}"
FISH_CONFIG="${FISH_CONFIG_DIR}/config.fish"

if [ -f "${FISH_CONFIG}" ]; then
  if ! grep -q 'XDG_BIN_HOME' "${FISH_CONFIG}"; then
    {
      printf '\n# Add XDG_BIN_HOME to PATH (Qompass lsp-ltex-plus installer)\n'
      printf 'set -q XDG_BIN_HOME; or set -Ux XDG_BIN_HOME $HOME/.local/bin\n'
      printf 'set -U fish_user_paths $XDG_BIN_HOME $fish_user_paths\n'
    } >> "${FISH_CONFIG}"
  fi
else
  {
    printf '# Add XDG_BIN_HOME to PATH (Qompass lsp-ltex-plus installer)\n'
    printf 'set -q XDG_BIN_HOME; or set -Ux XDG_BIN_HOME $HOME/.local/bin\n'
    printf 'set -U fish_user_paths $XDG_BIN_HOME $fish_user_paths\n'
  } > "${FISH_CONFIG}"
fi

echo "ltex-ls-plus installed. Restart your shell to pick up PATH changes."
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/texlab_ls.lua">texlab_ls</a>
      </li>
            <p>
      <a href="https://github.com/latex-lsp/texlab">Texlab LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
XDG_DATA_HOME="${XDG_DATA_HOME:-"$HOME/.local/share"}"
XDG_BIN_HOME="${XDG_BIN_HOME:-"$HOME/.local/bin"}"
TEXLAB_DATA_DIR="${XDG_DATA_HOME}/lsp-texlab"
BIN_DIR="${XDG_BIN_HOME}"
REPO="latex-lsp/texlab"
LATEST_TAG="$(curl -sSfL "https://api.github.com/repos/${REPO}/releases/latest" \
  | grep -Eo '"tag_name":\s*"[^"]+"' \
  | sed -E 's/.*"([^"]+)".*/\1/')"
OS="linux"
ARCH="x86_64"
ARCHIVE_NAME="texlab-${OS}-${ARCH}.tar.gz"
INSTALL_DIR="${TEXLAB_DATA_DIR}/${LATEST_TAG}"
echo "Installing texlab ${LATEST_TAG} to ${INSTALL_DIR}"
mkdir -p "${TEXLAB_DATA_DIR}" "${BIN_DIR}"
curl -sSfL "https://github.com/${REPO}/releases/download/${LATEST_TAG}/${ARCHIVE_NAME}" \
  -o "/tmp/${ARCHIVE_NAME}"
rm -rf "${INSTALL_DIR}"
mkdir -p "${INSTALL_DIR}"
tar -xzf "/tmp/${ARCHIVE_NAME}" -C "${INSTALL_DIR}"
if [ ! -x "${INSTALL_DIR}/texlab" ]; then
  echo "Could not find texlab binary in ${INSTALL_DIR}" >&2
  exit 1
fi
WRAPPER="${BIN_DIR}/texlab"
cat > "${WRAPPER}" <<EOF
#!/usr/bin/env sh
exec "${INSTALL_DIR}/texlab" "\$@"
EOF
chmod +x "${WRAPPER}"
if [ -f "${HOME}/.bashrc" ]; then
  if ! grep -q 'XDG_BIN_HOME' "${HOME}/.bashrc"; then
    {
      printf '\n# Add XDG_BIN_HOME to PATH (Texlab installer)\n'
      printf 'export XDG_BIN_HOME="${XDG_BIN_HOME:-$HOME/.local/bin}"\n'
      printf 'export PATH="$XDG_BIN_HOME:$PATH"\n'
    } >> "${HOME}/.bashrc"
  fi
fi
FISH_CONFIG_DIR="${HOME}/.config/fish}"
mkdir -p "${FISH_CONFIG_DIR}"
FISH_CONFIG="${FISH_CONFIG_DIR}/config.fish"
if [ -f "${FISH_CONFIG}" ]; then
  if ! grep -q 'XDG_BIN_HOME' "${FISH_CONFIG}"; then
    {
      printf '\n# Add XDG_BIN_HOME to PATH (Texlab installer)\n'
      printf 'set -q XDG_BIN_HOME; or set -Ux XDG_BIN_HOME $HOME/.local/bin\n'
      printf 'set -U fish_user_paths $XDG_BIN_HOME $fish_user_paths\n'
    } >> "${FISH_CONFIG}"
  fi
else
  {
    printf '# Add XDG_BIN_HOME to PATH (Texlab installer)\n'
    printf 'set -q XDG_BIN_HOME; or set -Ux XDG_BIN_HOME $HOME/.local/bin\n'
    printf 'set -U fish_user_paths $XDG_BIN_HOME $fish_user_paths\n'
  } > "${FISH_CONFIG}"
fi
echo "texlab installed. Restart your shell to pick up PATH changes."
```

</div>
    </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/llvm/llvm.svg"
           alt="llvm" width="60" height="60" title="llvm" />
    </div>
    <strong>LLVM</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/mlir_ls.lua">mlir_ls</a>
      </li>
      <p>
      <a href="https://mlir.llvm.org/docs/Tools/MLIRLSP/#mlir-lsp-language-server--mlir-lsp-server=
">MLIR LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
git clone https://github.com/llvm/llvm-project.git --recursive \
cd llvm-project
mkdir build && cd build
cmake -G Ninja ../llvm \
  -DLLVM_ENABLE_PROJECTS="mlir" \
  -DCMAKE_BUILD_TYPE=Release \
 -DCMAKE_INSTALL_PREFIX=$HOME/.local \
ninja mlir-lsp-server mlir-pdll-lsp-server \
ninja install
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/mlirpdll_ls.lua">mlirpdll_ls</a>
      </li>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/tblgen_ls.lua">tblgen_ls</a>
      </li>
    </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/logic/logic.svg"
           alt="logic" width="60" height="60" title="Logic" />
    </div>
    <strong>Logic</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/dolmen_ls.lua">dolmen_ls</a>
      </li>
      <p>
      <a href="https://github.com/Gbury/dolmen/blob/master/doc/lsp.md">Dolmen LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
opam pin add https://github.com/Gbury/dolmen.git
```

</div>
  </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/lua/lua.svg"
           alt="lua" width="60" height="60" title="lua" />
    </div>
    <strong>Lua</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/lua_ls.lua">lua_ls</a>
            <p>
      <a href="https://luals.github.io/">Lua LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
luarocks --lua-version=5.1 install lua-language-server
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/emmylua_ls.lua">emmylua_ls</a>
      </li>
             <p>
      <a href="https://github.com/EmmyLuaLs/emmylua-analyzer-rust">Emmylua_ls LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
 cargo install --git https://github.com/EmmyLuaLs/emmylua-analyzer-rust schema_json_gen emmylua_ls emmylua_check emmylua_code_style emmylua_doc_cli
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/stylua_ls.lua">stylua_ls</a>
      </li>
    </ul>
              <p>
      <a href="https://github.com/JohnnyMorganz/StyLua">Stylua LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/JohnnyMorganz/StyLua stylua --features luajit
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/luau/luau.svg"
           alt="lua" width="60" height="60" title="lua" />
    </div>
    <strong>Luau</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/luau_ls.lua">luau_ls</a>
      </li>
            <p>
      <a href="https://github.com/JohnnyMorganz/luau-lsp">luau_ls LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
git clone https://github.com/JohnnyMorganz/luau-lsp.git --recurse-submodules \
cd luau-lsp && mkdir -p build && cd build \
cmake -S .. -B . \
-DCMAKE_BUILD_TYPE=Release \
-DCMAKE_CXX_FLAGS="-Wno-deprecated-literal-operator" \
-DCMAKE_INSTALL_PREFIX="$HOME/.local" && ninja \
cp luau-lsp ~/.local/bin
```

</div>
</blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/lwc/lwc.svg"
           alt="lwc" width="60" height="60" title="LWC" />
    </div>
    <strong>LWC</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/lwc_ls.lua">lwc_ls</a>
      </li>
       <p>
      <a href="https://github.com/forcedotcom/lightning-language-server/">LWC LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g @salesforce/lwc-language-server@latest
```

   </div>
    </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/make/make.svg"
           alt="make" width="60" height="60" title="Make" />
    </div>
    <strong>Make</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
          <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/autotoo_ls.lua">autotoo_ls</a>
      </li>
         <p>
      <a href="https://autotools-language-server.readthedocs.io/en/latest/">AutoTools LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
 pip install autotools-language-server
```

## OR

```bash
uv tool install autotools-language-server
```

   </div>
    </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/markdown/markdown.svg"
           alt="lua" width="60" height="60" title="Markdown" />
    </div>
    <strong>Markdown</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
        <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/markdownoxide_ls.lua">markdownoxide_ls</a>
      </li>
          <p>
      <a href="https://github.com/Feel-ix-343/markdown-oxide">Moxide LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/Feel-ix-343/markdown-oxide
```

   </div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/marksman_ls.lua">marksman_ls</a>
      </li>
          <p>
      <a href="https://github.com/artempyanykh/marksman">Marksman LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
git clone https://github.com/artempyanykh/marksman.git --recursive && cd marksman
git fetch --all && git submodule update --init --recursive \
make install PREFIX="$HOME/.local"
```

   </div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/mdxana_ls.lua">mdxana_ls</a>
      </li>
        <p>
      <a href="https://github.com/mdx-js/mdx-analyzer">Mdx Analyzer LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g @mdx-js/typescript-plugin@latest
```

   </div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/remark_ls.lua">remark_ls</a>
      </li>
          <p>
      <a href="https://github.com/remarkjs/remark-language-server">Remark LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g remark-language-server@latest

```

   </div>
      <p>
      <a href="https://github.com/rvben/rumdl">Rumdl LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/rvben/rumdl
```

   </div>
         </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/matlab/matlab.svg"
           alt="matlab" width="60" height="60" title="Matlab" />
    </div>
    <strong>Matlab</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/matlab_ls.lua">matlab_ls</a>
      </li>
              <p>
      <a href="https://github.com/mathworks/MATLAB-language-server">Matlab LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
git clone https://github.com/mathworks/MATLAB-language-server.git && \
cd MATLAB-language-server && \
npm install && \
cd src/licensing/gui && npm install && cd ../../.. && \
npm run compile && \
mkdir -p ~/.local/share/matlab-language-server && \
cp -r out/* ~/.local/share/matlab-language-server/ && \
mkdir -p ~/.local/bin && \
cat > ~/.local/bin/matlab-language-server << 'EOF'
#!/bin/bash
exec node ~/.local/share/matlab-language-server/index.js "$@"
EOF
chmod +x ~/.local/bin/matlab-language-server && \
echo "MATLAB Language Server installed to ~/.local/bin/matlab-language-server"
```

   </div>
      <p>
      <a href="https://github.com/rvben/rumdl">Rumdl LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/rvben/rumdl
```

   </div>
    </ul>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/mojo/mojo.svg"
           alt="mojo" width="60" height="60" title="Mojo" />
    </div>
    <strong>Mojo</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/mojo_ls.lua">mojo_ls</a>
      </li>
         </ul>
        <p>
      <a href="https://github.com/modular/modular">Mojo Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
set -euo pipefail
: "${XDG_CONFIG_HOME:=$HOME/.config}"
: "${XDG_DATA_HOME:=$HOME/.local/share}"
: "${XDG_CACHE_HOME:=$HOME/.cache}"
: "${XDG_STATE_HOME:=$HOME/.local/state}"
export XDG_CONFIG_HOME XDG_DATA_HOME XDG_CACHE_HOME XDG_STATE_HOME
install_pixi() {
  if command -v pixi >/dev/null 2>&1; then
    echo "pixi already installed at: $(command -v pixi)"
    return
  fi
  if ! command -v cargo >/dev/null 2>&1; then
    echo "Error: cargo not found in PATH. Please install Rust/cargo first." >&2
    exit 1
  fi
  cargo install pixi
}
configure_pixi() {
  local pixi_config_dir="$XDG_CONFIG_HOME/pixi"
  local pixi_config_file="$pixi_config_dir/config.toml"

  mkdir -p "$pixi_config_dir"

  if [ ! -f "$pixi_config_file" ]; then
    cat > "$pixi_config_file" <<'EOF'
# Reference: https://prefix-dev.github.io/pixi/
default-channels = ["conda-forge"]
change-ps1 = true
tls-no-verify = false

[pypi-config]
index-url = "https://pypi.org/simple"
extra-index-urls = []
keyring-provider = "subprocess"
EOF
    echo "Created pixi config: $pixi_config_file"
  else
    echo "pixi config already exists: $pixi_config_file"
  fi
  local pixi_manifest_dir="$XDG_CONFIG_HOME/pixi/manifests"
  mkdir -p "$pixi_manifest_dir"
}
link_mojo_tools() {
  local mojo_env_dir="$XDG_DATA_HOME/mojo/.pixi/envs/default"
  local mojo_bin_dir="$mojo_env_dir/bin"
  local user_bin_dir="$HOME/.local/bin"
  mkdir -p "$user_bin_dir"
  if [ ! -x "$mojo_bin_dir/mojo-lsp-server" ]; then
    echo "Warning: $mojo_bin_dir/mojo-lsp-server not found or not executable." >&2
  else
    ln -sf "$mojo_bin_dir/mojo-lsp-server" "$user_bin_dir/mojo-lsp-server"
    echo "Linked mojo-lsp-server -> $user_bin_dir/mojo-lsp-server"
  fi
  if [ ! -x "$mojo_bin_dir/mojo-lldb-dap" ]; then
    echo "Warning: $mojo_bin_dir/mojo-lldb-dap not found or not executable." >&2
  else
    ln -sf "$mojo_bin_dir/mojo-lldb-dap" "$user_bin_dir/mojo-lldb-dap"
    echo "Linked mojo-lldb-dap -> $user_bin_dir/mojo-lldb-dap"
  fi
}
main() {
  install_pixi
  configure_pixi
  link_mojo_tools
}

main "$@"
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/muon/muon.svg"
           alt="muon" width="60" height="60" title="Muon" />
    </div>
    <strong>Muon</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/muon_ls.lua">muon_ls</a>
      </li>
             <p>
      <a href="https://muon.build">Muon Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
git clone https://github.com/muon-build/muon.git && cd muon && ./bootstrap.sh build \
&& build/muon-bootstrap setup build && build/muon-bootstrap -C build samu \
&& build/muon-bootstrap -C build test && sudo build/muon-bootstrap -C build install
```

   </div>
    </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/nginx/nginx.svg"
           alt="nginx" width="60" height="60" title="Nginx" />
    </div>
    <strong>Nginx</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/nginx_ls.lua">nginx_ls</a>
      </li>
             <p>
      <a href="https://github.com/pappasam/nginx-language-server">Nginx LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
 pip install -U nginx-language-server
```

   </div>
        </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/nickel/nickel.svg"
           alt="nickel" width="60" height="60" title="Nickel" />
    </div>
    <strong>Nickel</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/nickel_ls.lua">nickel_ls</a>
      </li>
        <p>
      <a href="https://github.com/tweag/nickel">Nickel LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/tweag/nickel nickel-language-server
```

   </div>
    </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/nix/nix.svg"
           alt="nix" width="60" height="60" title="Nix" />
    </div>
    <strong>Nix</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/nil_ls.lua">nil_ls</a>
      </li>
             <p>
      <a href="https://github.com/oxalica/nil">Nil LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/oxalica/nil nil
```

\#OR

```bash
nix profile install nixpkgs#nil
```

   </div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/nixd_ls.lua">nixd_ls</a>
      </li>
        <p>
      <a href="https://github.com/nix-community/nixd">Nixd LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
nix profile install github:nix-community/nixd
```

   </div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/statix_ls.lua">statix_ls</a>
      </li>
    </ul>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/nobl9/nobl9.svg"
           alt="racket" width="60" height="60" title="Racket" />
    </div>
    <strong>Nobl9</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/nobl9_ls.lua">nobl9_ls</a>
      </li>
    </ul>
        <p>
      <a href="https://github.com/nobl9/nobl9-language-server">Nobl9 LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/nobl9/nobl9-language-server/cmd/nobl9-language-server@latest
```

   </div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/ocaml/ocaml.svg"
           alt="ocaml" width="60" height="60" title="Ocaml" />
    </div>
    <strong>Ocaml</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ocaml_ls.lua">ocaml_ls</a>
      </li>
    </ul>
  </blockquote>
</details>
  <details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/odin/odin.svg"
           alt="odin" width="60" height="60" title="Odin" />
    </div>
    <strong>Odin</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/o_ls.lua">o_ls</a>
      </li>
        <p>
      <a href="https://github.com/DanielGavin/ols">Odin LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
git clone https://github.com/DanielGavin/ols.git --recursive \
cd ols && git fetch --all && git checkout dev-2025-11 \
./build.sh && ./odinfmt.sh \
mv ols ~/.local/bin \
mv odinfmt ~/.local/bin
```

   </div>
    </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/openfoam/openfoam.svg"
           alt="openfoam" width="60" height="60" title="OpenFOAM" />
    </div>
    <strong>OpenFOAM</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/foam_ls.lua">foam_ls</a>
      </li>
                         <p>
      <a href="https://github.com/FoamScience/foam-language-server">Foam LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g foam-language-server@latest
```

   </div>
</ul>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/opa/opa.svg"
           alt="openpolicyagent" width="60" height="60" title="OpenPolicyAgent" />
    </div>
    <strong>OpenPolicyAgent</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/regal_ls.lua">regal_ls</a>
      </li>
         </ul>
        <p>
      <a href="https://github.com/StyraInc/regal">OPA Regal LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
curl -L -o ~/.local/bin/regal \
  "https://github.com/open-policy-agent/regal/releases/latest/download/regal_Linux_x86_64"

chmod +x ~/.local/bin/regal
```

</div>
 <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/rego_ls.lua">rego_ls</a>
      </li>
         </ul>
        <p>
      <a href="https://github.com/kitagry/regols">OPA Rego LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/kitagry/regols@latest
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/openscad/openscad.svg"
           alt="openscad" width="60" height="60" title="OpenSCAD" />
    </div>
    <strong>OpenSCAD</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/openscad_ls.lua">openscad_ls</a>
      </li>
    </ul>
     <p>
      <a href="https://github.com/Leathong/openscad-LSP">OpenSCAD LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/Leathong/openscad-LSP
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Pact</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/pact_ls.lua">pact_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/kadena-io/pact">Pact LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Pact -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Pascal</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/pas_ls.lua">pas_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/genericptr/pasls">Pascal LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Pascal -->
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/perl/perl.svg"
           alt="perl" width="60" height="60" title="Perl" />
    </div>
    <strong>Perl</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/perl_ls.lua">perl_ls</a>
      </li>
       <p>
      <a href="https://github.com/richterger/Perl-LanguageServer/tree/master/clients/vscode/perl"> Perl LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cpanm Perl::LanguageServer
```

# OR

```bash
cpan Perl::LanguageServer
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/perlp_ls.lua">perlp_ls</a>
      </li>
       <p>
      <a href="https://github.com/FractalBoy/perl-language-server">PerlP LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cpan PLS
```

# OR

```bash
cpanm PLS
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/perlnav_ls.lua">perlnav_ls</a>
      </li>
            <p>
      <a href="https://github.com/bscan/PerlNavigator/tree/main"> Perl Navigator Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
mkdir -p "$HOME/.local/bin"
cd "$(mktemp -d)"
curl -L -o perlnavigator.zip \
  "https://github.com/bscan/PerlNavigator/releases/latest/download/perlnavigator-linux-x86_64.zip"
unzip perlnavigator.zip
cd perlnavigator-linux-x86_64
chmod +x perlnavigator
mv perlnavigator "$HOME/.local/bin/"
```

</div>
         </ul>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Pest</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/pest_ls.lua">pest_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/pest-parser/pest">Pest LSP Reference</a>
      <!-- VERIFY: upstream URL for Pest (unconfirmed) -->
    </p>
    <!-- VERIFY: install command for Pest -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install pest-language-server
```

</div>
  </blockquote>
</details>
 <details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/php/php.svg"
           alt="php" width="60" height="60" title="PHP" />
    </div>
    <strong>PHP</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/intelephense_ls.lua">intelephense_ls</a>
      </li>
       <p>
      <a href="https://intelephense.com/docs">Intelephense LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g intelephense@latest
```

   </div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/phpactor_ls.lua">phpactor_ls</a>
      </li>
         <p>
      <a href="https://phpactor.readthedocs.io/en/master/reference/configuration.html">PHPActor LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
PHP_BIN="${PHP_BIN:-php}"
INSTALL_DIR="${HOME}/.local/bin"
PHAR_URL="https://github.com/phpactor/phpactor/releases/latest/download/phpactor.phar"
TMP_PHAR="$(mktemp)"
if ! command -v "$PHP_BIN" >/dev/null 2>&1; then
  echo "php not found in PATH" >&2
  exit 1
fi
mkdir -p "${INSTALL_DIR}"
curl -fL "${PHAR_URL}" -o "${TMP_PHAR}"
chmod +x "${TMP_PHAR}"
mv "${TMP_PHAR}" "${INSTALL_DIR}/phpactor"
phpactor status || {
  echo "phpactor status failed; ensure ${INSTALL_DIR} is in PATH and PHP deps are OK." >&2
}
```

   </div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/laravel_ls.lua">laravel_ls</a>
      </li>
       <p>
      <a href="https://github.com/laravel-ls/laravel-ls">Laravel LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/laravel-ls/laravel-ls/cmd/laravel-ls@latest
```

```
```

   </div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/psalm_ls.lua">psalm_ls</a>
      </li>
       <p>
      <a href="https://github.com/vimeo/psalm">Psalm LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
composer global require vimeo/psalm
```

   </div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/phan_ls.lua">phan_ls</a>
      </li>
         <p>
      <a href="https://github.com/phan/phan">Phan LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
composer require phan/phan
```

   </div>
    </ul>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>PICO-8</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/pico8_ls.lua">pico8_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/japhib/pico8-ls">PICO-8 LSP Reference</a>
      <!-- VERIFY: upstream URL for PICO-8 (unconfirmed) -->
    </p>
    <!-- VERIFY: install command for PICO-8 -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install pico8-ls
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>PL/I</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/pli_ls.lua">pli_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for PL/I -->
    </p>
    <!-- VERIFY: install command for PL/I -->
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/plantuml/plantuml.svg"
           alt="plantuml" width="60" height="60" title="PlantUML" />
    </div>
    <strong>PlantUML</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/plantuml_ls.lua">plantuml_ls</a>
      </li>
    </ul>
     <p>
      <a href="https://github.com/ptdewey/plantuml-lsp">PlantUML LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/ptdewey/plantuml-lsp@latest
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Please</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/please_ls.lua">please_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/thought-machine/please">Please LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Please -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Poryscript</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/poryscript_ls.lua">poryscript_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/huderlem/poryscript">Poryscript LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Poryscript -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install poryscript
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/postgresql/postgresql.svg"
           alt="postgresql" width="60" height="60" title="Postgresql" />
    </div>
    <strong>Postgresql</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/postgres_ls.lua">postgres_ls</a>
           </li>
             <p>
              <a href="https://github.com/phan/phan">PostGres LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
mkdir -p ~/.local/bin && cd ~/.local/bin
curl -L \
  https://github.com/supabase-community/postgres-language-server/releases/latest/download/postgres-language-server_x86_64-unknown-linux-gnu --recursive \
  -o postgres-language-server
chmod +x postgres-language-server
```

 </div>
<li>
<a href="https://github.com/qompassai/diver/blob/main/lsp/postgrestoo_ls.lua">postgrestoo_ls</a>
</li>
 <p>
      <a href="https://pg-language-server.com/latest/">PostgresTools LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
export REPO="supabase-community/postgres-language-server"
export INSTALL_DIR="$HOME/.local/bin"
export NAME="postgres-language-server"
arch=$(uname -m)
case "$arch" in
  x86_64|amd64)   arch="x86_64" ;;
  aarch64|arm64)  arch="aarch64" ;;
  *) echo "Unsupported arch: $arch" >&2; exit 1 ;;
esac
os=$(uname -s)
case "$os" in
  Linux)  os="unknown-linux-gnu" ;;
  *) echo "This script is for Linux only."; exit 1 ;;
esac
bin="${NAME}_${arch}-${os}"
url="https://github.com/$REPO/releases/latest/download/$bin"
mkdir -p "$INSTALL_DIR"
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
if command -v curl >/dev/null 2>&1; then
  curl -L "$url" -o "$tmp"
else
  wget -O "$tmp" "$url"
fi
mv "$tmp" "$INSTALL_DIR/$NAME"
chmod +x "$INSTALL_DIR/$NAME"
echo "Installed to $INSTALL_DIR/$NAME"
echo "Ensure $INSTALL_DIR is in your PATH, then run:"
echo "  $NAME --help"

```

  </div>
</ul>
</blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/powershell/powershell.svg"
           alt="powershell" width="60" height="60" title="Powershell" />
    </div>
    <strong>Powershell</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/pwrshelles_ls.lua">pwrshelles_ls</a>
      </li>
        <p>
      <a href="https://github.com/PowerShell/PowerShellEditorServices">Powershell LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
mkdir -p ~/.local/share/powershell-editor-services && \
cd ~/.local/share/powershell-editor-services && \
curl -s https://api.github.com/repos/PowerShell/PowerShellEditorServices/releases/latest | \
grep "browser_download_url.*PowerShellEditorServices.zip" | \
cut -d '"' -f 4 | \
xargs curl -L -o pses.zip && \
unzip -q pses.zip && \
rm pses.zip
```

   </div>
    </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/prisma/prisma.svg"
           alt="prisma" width="60" height="60" title="Prisma" />
    </div>
    <strong>Prisma</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/prisma_ls.lua">prisma_ls</a>
      </li>
           <p>
      <a href="https://www.npmjs.com/package/@prisma/language-server">Prisma LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g @prisma/language-server@latest
```

   </div>
    </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/protobuf/protobuf.svg"
           alt="protobuf" width="60" height="60" title="Protobuf" />
    </div>
    <strong>Protobuf</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/proto_ls.lua">proto_ls</a>
      </li>
        <p>
      <a href="https://buf.build/docs/">Protobuf LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/coder3101/protols
```

   </div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/buf_ls.lua">buf_ls</a>
      </li>
    </ul>
           <p>
      <a href="https://buf.build/docs/">Buf LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/bufbuild/buf/cmd/buf@latest
```

   </div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Protobuf (pbls)</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/pb_ls.lua">pb_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for Protobuf -->
    </p>
    <!-- VERIFY: install command for Protobuf -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Pug</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/pug_ls.lua">pug_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/opa-oz/pug-lsp">Pug LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Pug -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g pug-lsp
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/puppet/puppet.svg"
           alt="puppet" width="60" height="60" title="Puppet" />
    </div>
    <strong>Puppet</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/puppet_ls.lua">puppet_ls</a>
      </li>
    </ul>
        <p>
      <a href="https://github.com/puppetlabs/puppet-editor-services">Puppet LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
export GEM_HOME="$HOME/.gem"
export GEM_PATH="$GEM_HOME"
export PATH="$HOME/.local/bin:$GEM_HOME/bin:$PATH"
git clone https://github.com/puppetlabs/puppet-editor-services.git && cd puppet-editor-services && bundle install  \
bundle exec rake gem_revendor
```

   </div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>PureScript</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/purescript_ls.lua">purescript_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/nwolverson/purescript-language-server">PureScript LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g purescript-language-server
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/python/python.svg"
           alt="python" width="60" height="60" title="Python" />
    </div>
    <strong>Python</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/basedpy_ls.lua">basedpy_ls</a>
      </li>
      <p>
      <a href="https://posit-dev.github.io/air/integration-github-actions.html">BasedPyright LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install basedpyright
```

   </div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/pyrefly_ls.lua">pyrefly_ls</a>
      </li>
             <p>
      <a href="https://pyrefly.org/">Pyrefly LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install pyrefly
```

   </div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ruff_ls.lua">ruff_ls</a>
      </li>
             <p>
      <a href="https://docs.astral.sh/ruff/">Ruff LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
curl -LsSf https://astral.sh/ruff/install.sh | sh
```

   </div>
         <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ty_ls.lua">ty_ls</a>
      </li>
    </ul>
       <p>
      <a href="https://posit-dev.github.io/air/integration-github-actions.html">Ty LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
uv tool install ty
```

# OR

```bash
pip install ty
```

   </div>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/qt/qt.svg"
           alt="qt" width="60" height="60" title="QT" />
    </div>
    <strong>QT</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/qml_ls.lua">qml_ls</a>
      </li>
    </ul>
           <p>
      <a href="https://doc-snapshots.qt.io/qt6-dev/qtqml-tooling-qmlls.html">QML LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
curl -L \
  -o qmlls-workflow-0.5-linux-x86_64.tar.xz \
  https://github.com/TheQtCompanyRnD/qmlls-workflow/releases/download/0.5/qmlls-workflow-0.5-linux-x86_64.tar.xz \
mkdir -p "$XDG_DATA_HOME/qmlls-workflow/0.5"
tar -xf qmlls-workflow-0.5-linux-x86_64.tar.xz \
  -C "$XDG_DATA_HOME/qmlls-workflow/0.5" \
ln -sf "$XDG_DATA_HOME/qmlls-workflow/0.5/bin/qmlls" \
       "$HOME/.local/bin/qmlls"
```

   </div>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/r/r.svg"
           alt="r" width="60" height="60" title="R" />
    </div>
    <strong>R</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/air_ls.lua">air_ls</a>
      </li>
    </ul>
         <p>
      <a href="https://posit-dev.github.io/air/integration-github-actions.html">Air LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/posit-dev/air air
```

   </div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Rech</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/rech_ls.lua">rech_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for Rech -->
    </p>
    <!-- VERIFY: install command for Rech -->
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/rescript/rescript.svg"
           alt="rescript" width="60" height="60" title="Rescript" />
    </div>
    <strong>Rescript</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/rescript_ls.lua">rescript_ls</a>
      </li>
    </ul>
        <p>
      <a href="https://github.com/rescript-lang/rescript-vscode/tree/master/server">Rescript LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g @rescript/language-server@latest
```

   </div>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/racket/racket.svg"
           alt="racket" width="60" height="60" title="Racket" />
    </div>
    <strong>Racket</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/racket_ls.lua">racket_ls</a>
      </li>
    </ul>
        <p>
      <a href="https://github.com/jeapostrophe/racket-langserver">Racket LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
raco pkg install racket-langserver
```

   </div>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/rascal/rascal.svg"
           alt="rascal" width="60" height="60" title="Rascal" />
    </div>
    <strong>Rascal</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/rascal_ls.lua">rascal_ls</a>
      </li>
    </ul>
        <p>
      <a href="https://github.com/usethesource/rascal-language-servers">Rascal LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g @usethesource/rascal-vscode-dsl-lsp-server@latest
```

   </div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>rnix</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/rnix_ls.lua">rnix_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/nix-community/rnix-lsp">rnix LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install rnix-lsp
```

</div>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/robot/robot.svg"
           alt="robot" width="60" height="60" title="Robot" />
    </div>
    <strong>Robot</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/robotcode_ls.lua">robotcode_ls</a>
      </li>
            <p>
      <a href="https://github.com/dcermak/rpm-spec-language-server">Robotcode LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install robotcode[all]
```

   </div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/robotframework_ls.lua">robotframework_ls</a>
      </li>
    </ul>
          <p>
      <a href="https://github.com/robocorp/robotframework-lsp">Robotframework LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install robotframework-lsp
```

   </div>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/redhat/redhat.svg"
           alt="redhat" width="60" height="60" title="redhat" />
    </div>
    <strong>Redhat Package Manager (RPM)</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/rpmspec_ls.lua">rpmspec_ls</a>
      </li>
    </ul>
        <p>
      <a href="https://github.com/dcermak/rpm-spec-language-server">RPMSPec LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install rpm-spec-language-server
```

   </div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Rocq</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/rocq_ls.lua">rocq_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/rocq-prover/vsrocq">Rocq LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Rocq -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
opam install vsrocq-language-server
```

</div>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/ruby/ruby.svg"
           alt="ruby" width="60" height="60" title="Ruby" />
    </div>
    <strong>Ruby</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/rubocop_ls.lua">rubocop_ls</a>
      </li>
                    <p>
      <a href="https://docs.rubocop.org/rubocop/1.81/index.html">Rubocop LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
gem install rubocop
```

   </div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ruby_ls.lua">ruby_ls</a>
      </li>
                    <p>
      <a href="https://shopify.github.io/ruby-lsp/">Ruby LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
gem install ruby-lsp
```

   </div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/sorbet_ls.lua">sorbet_ls</a>
      </li>
                    <p>
      <a href="https://sorbet.org/docs/lsp">Sorbet LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
gem install sorbet sorbet-runtime
```

   </div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/steep_ls.lua">steep_ls</a>
      </li>
                    <p>
      <a href="https://github.com/soutaro/steep?tab=readme-ov-file">Steep LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
gem install steep
```

   </div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/standardrb_ls.lua">standardrb_ls</a>
      </li>
                    <p>
      <a href="https://github.com/standardrb/standard">StandardRB LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
gem install standard
```

   </div>
       <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/stimulus_ls.lua">stimulus_ls</a>
      </li>
                    <p>
      <a href="https://github.com/marcoroth/stimulus-lsp">Stimulus LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g stimulus-language-server@latest
```

   </div>
     <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/stree_ls.lua">stree_ls</a>
      </li>
                    <p>
      <a href="https://ruby-syntax-tree.github.io/syntax_tree/">SyntaxTree LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
gem install syntax_tree
```

   </div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/typeprof_ls.lua">typeprof_ls</a>
      </li>
    </ul>
                  <p>
      <a href="https://github.com/ruby/typeprof">TypeProf LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
gem install typeprof
```

   </div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Rumdl</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/rumdl_ls.lua">rumdl_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/rvben/rumdl">Rumdl LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Rumdl -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install rumdl
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Rune</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/rune_ls.lua">rune_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/rune-rs/rune">Rune LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Rune -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install rune-cli
```

</div>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/rust/rust.svg"
           alt="rust" width="60" height="60" title="Rust" />
    </div>
    <strong>Rust</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/bacon_ls.lua">bacon_ls</a>
      </li>
                 <p>
      <a href="https://dystroy.org/bacon/">Bacon LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/Canop/bacon --features "clipboard sound"
```

   </div>
              <p>
      <a href="https://github.com/pest-parser/pest-ide-tools">Pest Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/pest-parser/pest-ide-tools
```

   </div>
  <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/rustana_ls.lua">rustana_ls</a>
      </li>
    </ul>
         <p>
      <a href="https://scalameta.org/metals/docs/editors/user-configuration">Rust_Analyzer LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/rust-lang/rust-analyzer rust-analyzer \
xtask proc-macro-srv-cli ungrammar2json
```

   </div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/sf/sf.svg"
           alt="python" width="60" height="60" title="Python" />
    </div>
    <strong>Salesforce: Apex, AgentScript, LWC, SOQL</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/agentscript_ls.lua">agentscript_ls</a>
      </li>
      <p>
      <a href="https://github.com/salesforce/agentscript">AgentScript Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install busbar-sf-agentscript-lsp
```

# OR

```bash
pnpm add -g -g @agentscript/lsp-server
```

   </div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/apex_ls.lua">apex_ls</a>
      </li>
             <p>
      <a
href="https://developer.salesforce.com/docs/platform/sfvscode-extensions/guide/apex-language-server.html">Apex LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
mkdir -p "${XDG_DATA_HOME}"/apex
cd "${XDG_DATA_HOME}"/apex
wget 'https://github.com/forcedotcom/salesforcedx-vscode/raw/main/packages/salesforcedx-vscode-apex/jars/apex-jorje-lsp.jar' -O apex-jorje-lsp.jar
```

   </div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/lwc_ls.lua">lwc_ls</a>
      </li>
             <p>
      <a href="https://developer.salesforce.com/docs/platform/lwc/guide/get-started-introduction.html">LWC LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
:TODO
```

   </div>
         <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/soql_ls.lua">soql_ls</a>
      </li>
    </ul>
       <p>
      <a href="https://github.com/forcedotcom/soql-language-server">SOQL LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
: "${XDG_DATA_HOME:=$HOME/.local/share}"
mkdir -p "$XDG_DATA_HOME/pnpm"
export PNPM_HOME="$XDG_DATA_HOME/pnpm"
export PATH="$PNPM_HOME/bin:$PATH"
pnpm config set global-bin-dir "$PNPM_HOME/bin"
pnpm add -g @salesforce/soql-language-server
```

# OR

```bash
npm install @salesforce/soql-language-server

```

   </div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Salt</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/salt_ls.lua">salt_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for Salt -->
    </p>
    <!-- VERIFY: install command for Salt -->
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/scala/scala.svg"
           alt="scala" width="60" height="60" title="Scala" />
    </div>
    <strong>Scala</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/metals_ls.lua">metals_ls</a>
      </li>
    </ul>
         <p>
      <a href="https://scalameta.org/metals/docs/editors/user-configuration">Metals LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
curl -fLo cs https://git.io/coursier-cli-"$(uname | tr LD ld)" && \
chmod +x cs && \
./cs install cs && \
rm cs && \
cs bootstrap \
  --java-opt -Xss4m \
  --java-opt -Xms100m \
  --java-opt -XX:+UseG1GC \
  --java-opt -XX:+UseStringDeduplication \
  org.scalameta:metals_2.13:1.6.3 \
  -o ~/bin/metals \
  -f
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Scheme</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/scheme_ls.lua">scheme_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for Scheme -->
    </p>
    <!-- VERIFY: install command for Scheme -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Selene 3P</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/selene3p_ls.lua">selene3p_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/antonk52/lua-3p-language-servers">Selene 3P LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g selene-3p-language-server
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>serve-d</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/served_ls.lua">served_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/Pure-D/serve-d">serve-d LSP Reference</a>
    </p>
    <!-- VERIFY: install command for serve-d -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
dub fetch served
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Shader</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/shader_ls.lua">shader_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for Shader -->
    </p>
    <!-- VERIFY: install command for Shader -->
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/bash/bash.svg"
           alt="shell" width="60" height="60" title="Shell" />
    </div>
    <strong>Shell</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/bash_ls.lua">bash_ls</a>
      </li>
                  <p>
      <a href="https://github.com/bash-lsp/bash-language-server">Bash LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g bash-language-server@latest
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/fish_ls.lua">fish_ls</a>
      </li>
       <p>
      <a href="https://www.fish-lsp.dev/">Fish LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g fish-lsp@latest
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/nu_ls.lua">nu_ls</a>
      </li>
                  <p>
      <a href="https://www.nushell.sh/">NuShell Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/nushell/nushell nu
#cargo install --git https://github.com/nushell/nushell nu_plugin_query  \
#cargo install nu_plugin_formats --git https://github.com/nushell/nushell  \
#cargo install nu_plugin_polars --git https://github.com/nushell/nushell
```

</div>
       <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/termux_ls.lua">termux_ls</a>
      </li>
    </ul>
      <p>
      <a href="https://github.com/termux/termux-language-server">Termux LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install slint-lsp
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Shopify Theme</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/shopifytheme_ls.lua">shopifytheme_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/Shopify/shopify-cli">Shopify Theme LSP Reference</a>
      <!-- VERIFY: upstream URL for Shopify Theme (unconfirmed) -->
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g @shopify/cli
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/slang/slang.svg"
           alt="slang" width="60" height="60" title="slang" />
    </div>
    <strong>Slang</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/slangd_ls.lua">slangd_ls</a>
      </li>
    </ul>
           <p>
      <a href="https://github.com/shader-slang/slang">Slang Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
git clone https://github.com/shader-slang/slang.git --recursive && cd slang \
cmake -B build -S . \
  -DCMAKE_BUILD_TYPE=Release \
  -DSLANG_ENABLE_SLANGD=ON \
  -DSLANG_ENABLE_SLANGC=ON \
  -DSLANG_ENABLE_SLANGI=ON \
  -DSLANG_ENABLE_SLANGRT=ON \
  -DSLANG_ENABLE_GFX=ON \
  -DSLANG_ENABLE_EXAMPLES=ON \
  -DSLANG_ENABLE_TESTS=ON \
  -DSLANG_ENABLE_SLANG_GLSLANG=ON \
  -DSLANG_ENABLE_DXIL=ON \
  -DSLANG_ENABLE_CUDA=ON \
  -DSLANG_ENABLE_OPTIX=OFF \
  -DSLANG_ENABLE_NVAPI=OFF \
  -DSLANG_ENABLE_AFTERMATH=OFF \
  -DSLANG_SLANG_LLVM_FLAVOR=FETCH_BINARY_IF_POSSIBLE && \
cmake --build build -j$(nproc) && sudo cmake --install build
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/slint/slint.svg"
           alt="slint" width="60" height="60" title="slint" />
    </div>
    <strong>Slint</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/slint_ls.lua">slint_ls</a>
      </li>
    </ul>
           <p>
      <a href="https://github.com/slint-ui/slint">Slint LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install slint-lsp
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Smarty</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/smarty_ls.lua">smarty_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for Smarty -->
    </p>
    <!-- VERIFY: install command for Smarty -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g smarty-language-server
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/smithy/smithy.svg"
           alt="smithy" width="60" height="60" title="smithy" />
    </div>
    <strong>Smithy</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/smithy_ls.lua">smithy_ls</a>
      </li>
    </ul>
      <p>
      <a href="https://smithy.io/2.0/index.html">Smithy LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
mkdir -p smithy-install/smithy && \
    curl -L https://github.com/smithy-lang/smithy/releases/download/1.65.0/smithy-cli-linux-x86_64.zip -o smithy-install/smithy-cli-linux-x86_64.zip && \
    unzip -qo smithy-install/smithy-cli-linux-x86_64.zip -d smithy-install && \
    mv smithy-install/smithy-cli-linux-x86_64/* smithy-install/smithy && \
curl -L 'https://github.com/smithy-lang/smithy/releases/download/1.65.0/smithy-cli-linux-x86_64.zip.{asc,sha256}' -o 'smithy-install/smithy-cli-linux-x86_64.zip.#1' && \
sudo smithy-install/smithy/install && rm -rf smithy-install/
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Snyk</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/snyk_ls.lua">snyk_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/snyk/snyk-ls">Snyk LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Snyk -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
# Download a release binary from
# https://github.com/snyk/snyk-ls/releases
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Solargraph</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/solargraph_ls.lua">solargraph_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://solargraph.org">Solargraph LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
gem install solargraph
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/solidity/solidity.svg"
           alt="solidity" width="60" height="60" title="solidity" />
    </div>
    <strong>Solidity</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/solc_ls.lua">solc_ls</a>
      </li>
              <p>
      <a href="https://docs.soliditylang.org/en/latest/installing-solidity.html">Solc LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g solc@latest
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/solidity_ls.lua">solidity_ls</a>
      </li>
           <p>
      <a href="https://github.com/qiuxiang/solidity-ls">Solidity LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g solidity-ls@latest
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/solang_ls.lua">solang_ls</a>
        <p>
      <a href="https://solang.readthedocs.io/en/latest/installing.html">Solang LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install solang
```

</div>
      </li>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/solidnomic_ls.lua">solidnomic_ls</a>
      </li>
    </ul>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Some Sass</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/somesass_ls.lua">somesass_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/wkillerud/some-sass">Some Sass LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g some-sass-language-server
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>SourceKit</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/sourcekit_ls.lua">sourcekit_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/swiftlang/sourcekit-lsp">SourceKit LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
# Ships with the Swift toolchain
```

</div>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/sparql/sparql.svg"
           alt="sparql" width="60" height="60" title="SparQL" />
    </div>
    <strong>SparQL</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/qlue_ls.lua">qlue_ls</a>
      </li>
         </ul>
        <p>
      <a href="https://github.com/IoannisNezis/Qlue-ls">Qlue LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/IoannisNezis/Qlue-ls
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Spyglass</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/spyglass_ls.lua">spyglass_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/SpyglassMC/Spyglass">Spyglass LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g @spyglassmc/language-server
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/mariadb/mariadb.svg"
           alt="SQL" width="60" height="60" title="SQL" />
    </div>
    <strong>SQL</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/sq_ls.lua">sq_ls</a>
      </li>
    </ul>
               <p>
      <a href="https://github.com/sqls-server/sqls">SQL LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/sqls-server/sqls@latest
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>sqruff</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/sqruff_ls.lua">sqruff_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/quarylabs/sqruff">sqruff LSP Reference</a>
    </p>
    <!-- VERIFY: install command for sqruff -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g sqruff
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/starlark/starlark.svg"
           alt="starlark" width="60" height="60" title="StarLark" />
    </div>
    <strong>StarLark</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/starlark_ls.lua">starlark_ls</a>
      </li>
    </ul>
        <p>
      <a href="https://github.com/facebookexperimental/starlark-rust/">Starlark LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/facebook/starlark-rust.git starlark_bin
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>starpls</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/starp_ls.lua">starp_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/withered-magic/starpls">starpls LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install starpls
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Stylable</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/styleable_ls.lua">styleable_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/wix/stylable">Stylable LSP Reference</a>
      <!-- VERIFY: upstream URL for Stylable (unconfirmed) -->
    </p>
    <!-- VERIFY: install command for Stylable -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g @stylable/cli
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>StyLua 3P</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/stylua3p_ls.lua">stylua3p_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/antonk52/lua-3p-language-servers">StyLua 3P LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g stylua-3p-language-server
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/svelte/svelte.svg"
           alt="svelte" width="60" height="60" title="Svelte" />
    </div>
    <strong>Svelte</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/svelte_ls.lua">svelte_ls</a>
      </li>
    </ul>
      <p>
      <a href="https://github.com/sveltejs/language-tools/tree/master/packages/language-server">Svelte LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g svelte-language-server@latest
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>svls</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/sv_ls.lua">sv_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/dalance/svls">svls LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install svls
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Sway</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/sway_ls.lua">sway_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/FuelLabs/sway">Sway LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Sway -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
# Install via the Fuel toolchain manager (fuelup)
# https://github.com/FuelLabs/fuelup
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>SWI-Prolog</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/prolog_ls.lua">prolog_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://www.swi-prolog.org">SWI-Prolog LSP Reference</a>
    </p>
    <!-- VERIFY: install command for SWI-Prolog -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
paru -S swi-prolog
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Symfony</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/symfony_ls.lua">symfony_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/symfony/language-tools">Symfony LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Symfony -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Sysl</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/sysl_ls.lua">sysl_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/anz-bank/sysl">Sysl LSP Reference</a>
      <!-- VERIFY: upstream URL for Sysl (unconfirmed) -->
    </p>
    <!-- VERIFY: install command for Sysl -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/anz-bank/sysl@latest
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/systemd/systemd.svg"
           alt="systemd" width="60" height="60" title="Systemd" />
    </div>
    <strong>Systemd</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/systemd_ls.lua">systemd_ls</a>
      </li>
    </ul>
               <p>
      <a href="https://github.com/JFryy/systemd-lsp">Systemd LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git  https://github.com/jfryy/systemd-lsp.git
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Tcl</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/tcl_ls.lua">tcl_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/nmoroze/tclint">Tcl LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install tclint
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>templ</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/templ_ls.lua">templ_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://templ.guide">templ LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/a-h/templ/cmd/templ@latest
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/terraform/terraform.svg"
           alt="terraform" width="60" height="60" title="Terraform" />
    </div>
    <strong>Terraform</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/terraform_ls.lua">terraform_ls</a>
      </li>
        </ul>
             <p>
      <a href="https://github.com/hashicorp/terraform-ls">Terraform LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/hashicorp/terraform-ls@latest
```

\#OR

```bash
git clone https://github.com/juliosueiras/terraform-lsp.git && cd terraform-lsp && nix-build
```

</div>
      <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/tflint_Ls.lua">tflint_Ls</a>
      </li>
    </ul>
        <p>
      <a href="https://github.com/terraform-linters/tflint">TFLint LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
curl -s https://raw.githubusercontent.com/terraform-linters/tflint/master/install_linux.sh | bash
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Theme Check</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/themecheck_ls.lua">themecheck_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/Shopify/theme-check">Theme Check LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Theme Check -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
gem install theme-check
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Tilt</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/tilt_ls.lua">tilt_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://docs.tilt.dev">Tilt LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
paru -S tilt
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/toml/toml.svg"
           alt="toml" width="60" height="60" title="TOML" />
    </div>
    <strong>TOML</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/taplo_ls.lua">taplo_ls</a>
      </li>
      <p>
      <a href="https://taplo.tamasfe.dev/cli/usage/language-server.html">Taplo LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/tamasfe/taplo taplo-cli --features lsp
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/tombi_ls.lua">tombi_ls</a>
      </li>
       <p>
      <a href="https://tombi-toml.github.io/tombi">Tombi LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install tombi
```

</div>
    </ul>
  </blockquote>
</details>
  <details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/tree/tree.svg"
           alt="typescript" width="60" height="60" title="Typescript" />
    </div>
    <strong>TreeSitter-Query</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/tsquery_ls.lua">tsquery_ls</a>
      </li>
    </ul>
<p>
      <a href="https://github.com/ribru17/ts_query_ls">TreeSitter-Query LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/ribru17/ts_query_ls ts_query_ls
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>tsc</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/tsc_ls.lua">tsc_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/microsoft/TypeScript">tsc LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g typescript
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>tsgo</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/tsgo_ls.lua">tsgo_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/microsoft/typescript-go">tsgo LSP Reference</a>
    </p>
    <!-- VERIFY: install command for tsgo -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g @typescript/native-preview
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>ttags</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ttags_ls.lua">ttags_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/npezza93/ttags">ttags LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
gem install ttags
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Turbo</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/turbo_ls.lua">turbo_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://www.npmjs.com/package/turbo-language-server">Turbo LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g turbo-language-server
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>TVM FFI Navigator</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/tvmffinav_ls.lua">tvmffinav_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/tqchen/ffi-navigator">TVM FFI Navigator LSP Reference</a>
    </p>
    <!-- VERIFY: install command for TVM FFI Navigator -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install ffi-navigator
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/twig/twig.svg"
           alt="twig" width="60" height="60" title="Twig" />
    </div>
    <strong>Twig</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/twiggy_ls.lua">twiggy_ls</a>
      </li>
      <p>
      <a href="https://github.com/moetelo/twiggy">Twiggy LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g twiggy-language-server@latest
```

</div>
    </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/typescript/typescript.svg"
           alt="typescript" width="60" height="60" title="typescript" />
    </div>
    <strong>Typescript</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ts_ls.lua">ts_ls</a>
      </li>
    </ul>
<p>
      <a href="https://www.npmjs.com/package/typescript-language-server">Typescript LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g typescript typescript-language-server@latest
```

</div>
  </blockquote>
</details>
  <details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/typespec/typespec.svg"
           alt="typespec" width="60" height="60" title="TypeSpec" />
    </div>
    <strong>Typespec</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/tsp_ls.lua">tsp_ls</a>
      </li>
<p>
      <a href="https://github.com/Myriad-Dreamin/tinymist">Typespec LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g @typespec/compiler@latest
```

</div>
    </ul>
  </blockquote>
</details>

<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/typst/typst.svg"
           alt="typst" width="60" height="60" title="Typst" />
    </div>
    <strong>Typst</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/tinymist_ls.lua">tinymist_ls</a>
      </li>
    </ul>
 <p>
      <a href="https://github.com/Myriad-Dreamin/tinymist">TinyMist Typst LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
curl -sSL https://github.com/hongjr03/tinymist-nightly-installer/releases/latest/download/run.sh | bash
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Uiua</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/uiua_ls.lua">uiua_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/uiua-lang/uiua">Uiua LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install uiua
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Ungrammar</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ungrammar_ls.lua">ungrammar_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/binhtran432k/ungrammar-language-features">Ungrammar LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Ungrammar -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install ungrammar-languageserver
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Unison</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/unison_ls.lua">unison_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/unisonweb/unison">Unison LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Unison -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
# Served by ucm over a socket; this config connects via netcat
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>uvls</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/uv_ls.lua">uv_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://codeberg.org/caradhras/uvls">uvls LSP Reference</a>
    </p>
    <!-- VERIFY: install command for uvls -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>V Analyzer</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/vana_ls.lua">vana_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/vlang/v-analyzer">V Analyzer LSP Reference</a>
    </p>
    <!-- VERIFY: install command for V Analyzer -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Vacuum</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/vacuum_ls.lua">vacuum_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/daveshanley/vacuum">Vacuum LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Vacuum -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
go install github.com/daveshanley/vacuum@latest
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/vala/vala.svg"
           alt="vala" width="60" height="60" title="Vala" />
    </div>
    <strong>Vala</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/vala_ls.lua">vala_ls</a>
      </li>
    </ul>
 <p>
      <a href="https://github.com/vala-lang/vala-language-server">Vala LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
export XDG_BIN_HOME="${XDG_BIN_HOME:-$HOME/.local/bin}"
mkdir -p "$XDG_DATA_HOME/verible" "$XDG_BIN_HOME"
cd "$XDG_DATA_HOME/verible"
git clone https://github.com/chipsalliance/verible.git --recursive .
bazel build -c opt //...
.github/bin/simple-install.sh "$XDG_BIN_HOME"
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Vale</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/vale_ls.lua">vale_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://vale.sh">Vale LSP Reference</a>
    </p>
    <!-- VERIFY: install command for Vale -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install vale-ls
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/verilog/verilog.svg"
           alt="Verilog" width="60" height="60" title="Verilog" />
    </div>
    <strong>Verilog</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/verible_ls.lua">verible_ls</a>
      </li>
  <p>
      <a href="https://github.com/chipsalliance/verible">Verible LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
export XDG_BIN_HOME="${XDG_BIN_HOME:-$HOME/.local/bin}"
mkdir -p "$XDG_DATA_HOME/verible" "$XDG_BIN_HOME"
cd "$XDG_DATA_HOME/verible"
if [ ! -d .git ]; then
  git clone https://github.com/chipsalliance/verible.git --recursive .
else
  git pull --rebase
  git submodule update --init --recursive
fi
bazel build -c opt //...
bazel build -c opt :install-binaries
.github/bin/simple-install.sh "$XDG_BIN_HOME"
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/veridian_ls.lua">veridian_ls</a>
      </li>
  <p>
      <a href="https://github.com/vivekmalneedi/veridian">Veridian LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/vivekmalneedi/veridian.git --all-features
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/veryl_ls.lua">veryl_ls</a>
      </li>
  <p>
      <a href="https://github.com/veryl-lang/veryl">Veryl LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git  https://github.com/veryl-lang/veryl veryl-ls
```

</div>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/svlang_ls.lua">svlang_ls</a>
      </li>
    </ul>
  <p>
      <a href="https://github.com/imc-trading/svlangserver">SVLang LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g @imc-trading/svlangserver@latest
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Vespa</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/vespa_ls.lua">vespa_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for Vespa -->
    </p>
    <!-- VERIFY: install command for Vespa -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>VHDL</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/vhdl_ls.lua">vhdl_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/VHDL-LS/rust_hdl">VHDL LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install vhdl_ls
```

</div>
  </blockquote>
</details>
<details>
   <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/vim/vim.svg"
           alt="vim" width="60" height="60" title="Vim" />
    </div>
    <strong>Vim</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/vim_ls.lua">vim_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/iamcco/vim-language-server">Vim LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g vim-language-server@latest
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>vimdoc</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/vimdoc_ls.lua">vimdoc_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/barrettruth/vimdoc-language-server">vimdoc LSP Reference</a>
      <!-- VERIFY: upstream URL for vimdoc (unconfirmed) -->
    </p>
    <!-- VERIFY: install command for vimdoc -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Visualforce</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/visualforce_ls.lua">visualforce_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for Visualforce -->
    </p>
    <!-- VERIFY: install command for Visualforce -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>vtsls</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/vts_ls.lua">vts_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/yioneko/vtsls">vtsls LSP Reference</a>
    </p>
    <!-- VERIFY: install command for vtsls -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g vtsls
```

</div>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/vue/vue.svg"
           alt="vue" width="60" height="60" title="Vue" />
    </div>
    <strong>Vue</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/vue_ls.lua">vue_ls</a>
      </li>
    </ul>
     <p>
      <a href="https://github.com/vuejs/language-tools/tree/master/packages/language-server">Wasm Language Tools LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g @vue/language-server@latest
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>WC</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/wc_ls.lua">wc_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/wc-toolkit/wc-language-server">WC LSP Reference</a>
    </p>
    <!-- VERIFY: install command for WC -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
npm install -g wc-language-server
```

</div>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/wasm/wasm.svg"
           alt="wasm" width="60" height="60" title="WASM" />
    </div>
    <strong>WebAssembly (WASM)</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/wasmlangtoo_ls.lua">wasmlangtoo_ls</a>
      </li>
    </ul>
      <p>
      <a href="https://github.com/g-plane/wasm-language-tools">Wasm Language Tools LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/g-plane/wasm-language-tools
```

</div>
  </blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/webgpu/webgpu.svg"
           alt="webgpu" width="60" height="60" title="webgpu" />
    </div>
    <strong>WebGPU</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/wgslana_ls.lua">wgslana_ls</a>
    </ul>
     <p>
      <a href="https://github.com/wgsl-analyzer/wgsl-analyzer">WGSL Analyzer LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install --git https://github.com/wgsl-analyzer/wgsl-analyzer wgsl-analyzer
```

</div>
</blockquote>
</details>
<details>
 <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/xml/xml.svg"
           alt="xml" width="60" height="60" title="XML" />
    </div>
    <strong>XML</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/lemminx_ls.lua">lemminx_ls</a>
          <p>
      <a href="https://github.com/eclipse-lemminx/lemminx?tab=readme-ov-file">Lemminx LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
git clone https://github.com/eclipse-lemminx/lemminx.git --recursive \
cd lemminx && ./mvnw clean verify
```

</div>
    </ul>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/yaml/yaml.svg"
           alt="yaml" width="60" height="60" title="YAML" />
    </div>
    <strong>YAML</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/yaml_ls.lua">yaml_ls</a>
        <p>
      <a href="https://github.com/redhat-developer/yaml-language-server">Yaml LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pnpm add -g yaml-language-server@latest
```

</div>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/yamllint_ls.lua">yamllint_ls</a>
    </ul>
    <p>
      <a href="https://yamllint.readthedocs.io/en/stable">Yamllint LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install yamllint
```

\#OR

```bash
uv tool install yamllint
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>YANG</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/yang_ls.lua">yang_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/TypeFox/yang-lsp">YANG LSP Reference</a>
      <!-- VERIFY: upstream URL for YANG (unconfirmed) -->
    </p>
    <!-- VERIFY: install command for YANG -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>YARA</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/y_ls.lua">y_ls</a>
      </li>
    </ul>
    <p>
      <!-- VERIFY: upstream URL for YARA -->
    </p>
    <!-- VERIFY: install command for YARA -->
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>YARA-X</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/yara_ls.lua">yara_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/VirusTotal/yara-x">YARA-X LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
git clone https://github.com/VirusTotal/yara-x
cd yara-x && cargo install --locked --path yara-x/ls
```

</div>
  </blockquote>
</details>
<details>
  <summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <div class="icon-row" style="display: flex; align-items: center; gap: 6px;">
      <img src="https://raw.githubusercontent.com/qompassai/svg/refs/heads/main/assets/icons/zig/zig.svg"
           alt="zig" width="60" height="60" title="Zig" />
    </div>
    <strong>Zig</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ziggy_ls.lua">ziggy_ls</a>
       <p>
      <a href="https://ziggy-lang.io/documentation/ziggy-lsp/">Ziggy LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
git clone https://github.com/kristoff-it/ziggy.git && cd ziggy && zig build -Doptimize=ReleaseSafe install
```

</div>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/ziggy_schema_ls.lua">ziggy_schema_ls</a>
       <p>
      <a href="https://ziggy-lang.io/documentation/ziggy-lsp/">Ziggy LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
git clone https://github.com/kristoff-it/ziggy.git && cd ziggy && zig build -Doptimize=ReleaseSafe installation
```

</div>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/z_ls.lua">z_ls</a>
    </ul>
       <p>
      <a href="https://zigtools.org/zls/install">Zig LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
git clone https://github.com/zigtools/zls && cd zls && zig build -Doptimize=ReleaseSafe
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Zizmor</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/zizmor_ls.lua">zizmor_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/zizmorcore/zizmor">Zizmor LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
cargo install zizmor
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>zk</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/zk_ls.lua">zk_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/zk-org/zk">zk LSP Reference</a>
    </p>
    <!-- VERIFY: install command for zk -->
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
paru -S zk
```

</div>
  </blockquote>
</details>
<details>
<summary style="font-size: 1.4em; font-weight: bold; padding: 15px; background: #667eea; color: white; border-radius: 10px; cursor: pointer; margin: 10px 0; display: flex; align-items: center; gap: 8px;">
    <strong>Zuban</strong>
  </summary>
  <blockquote style="font-size: 1.2em; line-height: 1.8; padding: 25px; background: #f8f9fa; border-left: 6px solid #667eea; border-radius: 8px; margin: 15px 0; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
    <ul>
      <li>
        <a href="https://github.com/qompassai/diver/blob/main/lsp/zuban_ls.lua">zuban_ls</a>
      </li>
    </ul>
    <p>
      <a href="https://github.com/zubanls/zuban">Zuban LSP Reference</a>
    </p>
 <div style="background: #f8f9fa; padding: 15px; border-radius: 5px; margin-top: 10px; font-family: monospace;">

```bash
pip install zuban
```

</div>
  </blockquote>
</details>
