![Buho](Header.svg)

<p align="center">Criado por <a href="https://github.com/kaoskinkae"><strong>kaoskinkae</strong></a> · Ajuda com o código · <strong>Codex</strong> (antes Claude)</p>

[🇬🇧 English](README.md) · [🇪🇸 Español](README.es.md) · [🇫🇷 Français](README.fr.md) · [🇩🇪 Deutsch](README.de.md) · [🇮🇹 Italiano](README.it.md) · **🇵🇹 Português**

**macOS 14+ · Intel · Apple silicon**

Os sensores de casa no Mac: temperatura, humidade, portas, água e baterias.

**[Buho-Swift.zip](https://github.com/kaoskinkae/buho/releases/latest/download/Buho-Swift.zip)** · [Swift / Xcode](Swift/) · [Releases](https://github.com/kaoskinkae/buho/releases) · [Changelog](CHANGELOG.md) · [Issues](https://github.com/kaoskinkae/buho/issues/new)

![Imagem com dados de exemplo](Screenshots/panel.png)

*Imagem com dados de exemplo*

## Funcionalidades

- Dois separadores: temperatura/humidade, e portas, movimento, vibração e água.
- Gráficos de hoje, semana, mês e ano.
- Avisos vermelhos de bateria fraca e vista no iPhone na Wi-Fi de casa com PIN.
- Seis idiomas e aviso de nova versão a partir deste repositório, instalada com um clique.

## Instalação

Descomprima **Buho-Swift.zip**, mova **Buho Swift.app** para Aplicações e abra-a. Procure a coruja na barra de menus. Use apenas uma versão de cada vez.

### Python · [Buho.zip](https://github.com/kaoskinkae/buho/raw/main/Buho.zip) · macOS Tahoe / Intel

1. Instale o Python 3 de [python.org](https://www.python.org/downloads/macos/).
2. Descomprima e arraste **Buho.app** para Aplicações.
3. Abra-a. Não está assinada: Definições do Sistema → Privacidade e segurança → **Abrir mesmo assim**.
4. A primeira vez precisa de Internet e demora alguns minutos.

## Ligar os sensores SmartLife

1. Crie um projeto Cloud em [platform.tuya.com](https://platform.tuya.com) (centro de dados: **Central Europe**) com **IoT Core**.
2. Devices → Link App Account → Add App Account e leia o QR com o SmartLife.
3. Na app, clique em **⚙️ Chaves** e cole o Access ID e o Access Secret.

As chaves e o histórico ficam no seu Mac.

## A ter em conta

- **Não é um alarme**: lê de poucos em poucos minutos e só com o Mac ativo. Mantenha os avisos do SmartLife.
- O histórico começa na instalação (a Tuya guarda cerca de 7 dias).
- O plano de teste da Tuya expira e tem de ser prolongado no site.
