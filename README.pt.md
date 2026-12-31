![Búho · SmartLife · macOS](Header.svg)

<p align="center"><a href="README.md">🇬🇧 English</a> · <a href="README.es.md">🇪🇸 Español</a> · <a href="README.fr.md">🇫🇷 Français</a> · <a href="README.de.md">🇩🇪 Deutsch</a> · <a href="README.it.md">🇮🇹 Italiano</a> · <strong>🇵🇹 Português</strong></p>

<h1 align="center">A sua casa na barra de menus</h1>
<p align="center">Compare as temperaturas das divisões e verifique no Mac se deixou uma janela aberta com os sensores SmartLife.</p>
<p align="center">
  <strong><a href="https://github.com/kaoskinkae/buho/releases/latest/download/Buho-Swift.zip">↓ Descarregar Búho para Mac</a></strong><br>
  <sub>v29 &nbsp; · &nbsp; macOS 14+ &nbsp; · &nbsp; Intel &amp; Apple silicon &nbsp; · &nbsp; SwiftUI</sub>
</p>

<p align="center">
  <a href="Screenshots/climate.png"><img src="Screenshots/climate.png" width="800" alt="Temperatura e humidade por divisão"></a>
</p>

| Portas, movimento e água | Uma semana na sala |
| :---: | :---: |
| [![Portas, movimento e água](Screenshots/sensors.png)](Screenshots/sensors.png) | [![Uma semana na sala](Screenshots/history.png)](Screenshots/history.png) |

<p align="center"><sub>Capturas em espanhol com dados de exemplo. Selecione uma imagem para a ampliar.</sub></p>

## [Novidades do Búho v29](https://github.com/kaoskinkae/buho/releases/tag/v29)

**Dispositivos por ligação nas Opções e novidades das versões numa só janela.**

Em Opções → Dispositivos, expanda cada ficha para consultar o modelo, o gateway, o estado e as leituras disponíveis. Um asterisco indica Wi-Fi provável.

Instale, ignore esta versão ou peça um lembrete para daí a 24 horas. A instalação automática está desativada por predefinição.

<p align="center"><a href="Screenshots/update29.png"><img src="Screenshots/update29.png" width="510" alt="Dispositivos por ligação nas Opções e novidades das versões numa só janela. (ES)"></a></p>

<details>
<summary>Versões anteriores</summary>

**v28** &nbsp; Balões mais pequenos e aviso compacto quando o Búho está atualizado.

**v27** &nbsp; Passe o rato sobre uma divisão para ver as mínimas e máximas de hoje e as respetivas horas.

**v26** &nbsp; Gráfico da bateria e autonomia estimada por divisão.

**v25** &nbsp; O ponto vermelho desaparece ao abrir o menu da coruja. Os alertas continuam disponíveis no centro de alertas. O ponto volta quando chega um novo alerta.

**v24** &nbsp; Os alertas aparecem primeiro e o ponto vermelho desaparece ao consultá-los. Procure atualizações em Opções.

**v23** &nbsp; Consulte as novidades antes de instalar e reveja as alterações anteriores.

**v22** &nbsp; Nova janela de opções e dois batimentos de asas a cada nova leitura.

**v21** &nbsp; Abra as opções no painel clicando na engrenagem à esquerda de Búho Link.

**v20** &nbsp; O Búho fica na barra de menus e oculta o ícone da Dock por predefinição. Para voltar a vê-lo, clique na coruja e desmarque Opções → Ocultar da Dock.

**v19** &nbsp; Em Relatórios encontra até 30 dias de ocorrências, mínimas e máximas de hoje, pilhas e exportação em PDF. Em Opções encontra idioma, alertas e ligações.

**v18** &nbsp; A coruja dá as boas-vindas, dorme à noite e acorda com os alertas. Clique na coruja do painel para consultar as ocorrências de hoje e ontem.

**v17** &nbsp; Escolha avisos de abertura e fecho separados para portas e janelas. A vibração tem um interruptor próprio.

**v16** &nbsp; Escolha o idioma pela bandeira e pelo nome no painel ou na barra de menus.

**v15** &nbsp; Configure os alertas e escolha o Mac preferido para consultar a Tuya. O Liquid Glass está desativado por predefinição. [Liquid Glass](Screenshots/glass.png) · [PDF (ES)](https://github.com/kaoskinkae/buho/releases/download/v15/Buho-Link-3-Mac.pdf)

</details>

Veja a contagem decrescente para a próxima leitura de temperatura e humidade, consulte os dados guardados ao abrir e procure atualizações no menu da coruja.

**Búho Link** &nbsp; Ative o Búho Link em cada Mac com as mesmas chaves Tuya para partilhar leituras e histórico na rede local.

## Funcionalidades

- Dois separadores: temperatura/humidade, e portas, movimento, vibração e água.
- Gráficos de hoje, semana, mês e ano.
- Avisos vermelhos de bateria fraca e vista no iPhone na Wi-Fi de casa com PIN.
- Seis idiomas e aviso de nova versão a partir deste repositório, instalada com um clique.

## Instalação

Descomprima **Buho-Swift.zip**, mova **Buho Swift.app** para Aplicações e abra-a. Procure a coruja na barra de menus.

## Ligar os sensores SmartLife

1. Crie um projeto Cloud em [platform.tuya.com](https://platform.tuya.com) (centro de dados: **Central Europe**) com **IoT Core**.
2. Devices → Link App Account → Add App Account e leia o QR com o SmartLife.
3. Na app, clique em **⚙️ Chaves** e cole o Access ID e o Access Secret.

As chaves e o histórico ficam no seu Mac.

## A ter em conta

- **Não é um alarme**: lê de poucos em poucos minutos e só com o Mac ativo. Mantenha os avisos do SmartLife.
- O histórico começa na instalação (a Tuya guarda cerca de 7 dias).
- O plano de teste da Tuya expira e tem de ser prolongado no site.

---

<p align="center"><a href="https://github.com/kaoskinkae/buho/releases">Novidades</a> · <a href="Swift/">Swift / Xcode</a> · <a href="https://github.com/kaoskinkae/buho/issues/new">Comunicar um problema</a></p>

<p align="center">Criado por <a href="https://github.com/kaoskinkae"><strong>kaoskinkae</strong></a> · Ajuda com o código · <strong>Codex</strong> (antes Claude)</p>
