"""Gera as maquetes do Mundial (página "Mundial" do canvas de design).
Identidade: prisma violeta + ouro sobre preto-violeta, um degrau acima do azul da Liga.
Uso: python3 montar_mundial.py  (lê blobs_mundial.json para os ids das imagens)"""
import json, os

SAIDA = "/home/claude/liga_design/project/"
B = json.load(open("/home/claude/mundial_aaa/blobs_mundial.json"))
COB = "/_blob/1af862f7e033773f2a0540ed020d86a3"
TROFEU = "/_blob/" + B["trofeu"]
ARENA = "/_blob/" + B["arena"]
GIRO = "/_blob/" + B["giro"]

# ---------------------------------------------------------------- dados de exemplo
REG = {
    "kaigen": ("Kaigen", "#3FC28E"), "nordhal": ("Nordhal", "#9CC7E8"), "valtoria": ("Valtória", "#E8606A"),
    "solmira": ("Solmira", "#E6BE4A"), "ilhas": ("Ilhas Corais", "#FF8A73"), "brasil": ("Brasil", "#48D18A"),
}
T = {}
def t(sigla, nome, cor, reg):
    T[sigla] = {"s": sigla, "n": nome, "c": cor, "r": reg}
for a in [("TJD", "Tigres de Jade", "#2FA37A"), ("LTN", "Lótus Negra", "#3B3F58"), ("DHS", "Dinastia Hoshi", "#C9A227"),
          ("RNN", "Rōnin Gaming", "#B33A3A"), ("MSD", "Maré de Seda", "#7FA8D6"), ("SKS", "Sakura Storm", "#E38FB0")]:
    t(*a, "kaigen")
for a in [("LBG", "Lobos de Gelo", "#8FB8D8"), ("FRD", "Fiorde Esports", "#2C5D8A"), ("MTF", "Martelo de Ferro", "#7C7F86"),
          ("ABR", "Aurora Boreal", "#5FD3B3"), ("CRV", "Corvos de Odal", "#2A2A33"), ("DKR", "Drakkar Club", "#B5652B")]:
    t(*a, "nordhal")
for a in [("ADR", "Adaga Rubra", "#A3242B"), ("FDV", "Falcões de Varno", "#D08A2E"), ("SBA", "Sombra Azul", "#2F4FA8"),
          ("CRP", "Coroa Partida", "#9B7BC0"), ("LNC", "Lince Gaming", "#C7B36B"), ("ESP", "Espora Club", "#5B6E3A")]:
    t(*a, "valtoria")
for a in [("OAS", "Oásis Esports", "#3FB6B0"), ("ESD", "Escaravelho Dourado", "#D9B23A"), ("DDS", "Dunas de Sal", "#E2CFA6"),
          ("MRG", "Miragem", "#C76B3A"), ("FDA", "Farol de Amar", "#F0E2B6"), ("SMM", "Simum Gaming", "#8C5A3C")]:
    t(*a, "solmira")
for a in [("RCV", "Recife Vivo", "#FF7F6B"), ("TDN", "Tubarões de Nalu", "#3E7CB1"), ("LGA", "Lagoa Azul", "#49C6E5"),
          ("MGB", "Mangue Bravo", "#5C8A4A"), ("OND", "Ondas Esports", "#7BD3C9")]:
    t(*a, "ilhas")
t("COB", "Cobalto", "#2E6BE6", "brasil")

# ---------------------------------------------------------------- peças visuais
OURO = "#F2C46B"
OURO_CLARO = "#FFE2A3"
PRISMA = "#C9BEFF"
TEXTO = "#EEEAFF"
SUAVE = "#B0A8D8"
FUNDO = "#07050F"
PAINEL = "#100C22"
BORDA = "#2E2752"
VERDE = "#5BE39A"
VERMELHO = "#FF7A86"

def lum(hexa):
    r, g, b = (int(hexa[i:i + 2], 16) / 255 for i in (1, 3, 5))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b

_ids = [0]
def brasao(sigla, tam=28, apagado=False):
    """Brasão: a imagem real para o Cobalto; escudo hexagonal na cor do time para os estrangeiros."""
    op = ";opacity:.38;filter:grayscale(.7)" if apagado else ""
    if sigla == "COB":
        return f'<img src="{COB}" alt="" style="width:{tam}px;height:{tam}px;flex-shrink:0{op}">'
    tm = T[sigla]
    _ids[0] += 1
    g = "g%d" % _ids[0]
    cor = tm["c"]
    letra = "#0B0816" if lum(cor) > 0.55 else "#FFFFFF"
    return (f'<svg width="{tam}" height="{tam}" viewBox="0 0 40 40" style="flex-shrink:0{op}" aria-hidden="true">'
            f'<defs><linearGradient id="{g}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{cor}"/>'
            f'<stop offset="1" stop-color="{cor}" stop-opacity=".55"/></linearGradient></defs>'
            f'<path d="M20 2l15.6 7v12.5C35.6 30 28.8 35.6 20 38 11.2 35.6 4.4 30 4.4 21.5V9z" fill="url(#{g})" stroke="#FFFFFF" stroke-opacity=".35" stroke-width="1.2"/>'
            f'<text x="20" y="24.5" text-anchor="middle" font-family="Barlow Condensed,sans-serif" font-weight="700" font-size="12.5" fill="{letra}">{sigla}</text></svg>')

def emblema(reg, tam=28):
    c = REG[reg][1]
    corpo = {
        "kaigen": f'<circle cx="24" cy="24" r="15" fill="none" stroke="{c}" stroke-width="4.5" stroke-dasharray="78 16" stroke-linecap="round" transform="rotate(-60 24 24)"/><circle cx="24" cy="24" r="4.5" fill="{c}"/>',
        "nordhal": f'<g stroke="{c}" stroke-width="3.6" stroke-linecap="round" fill="none"><path d="M24 5v38M7.5 14.5l33 19M7.5 33.5l33-19"/><path d="M19 9l5 4 5-4M19 39l5-4 5 4"/></g>',
        "valtoria": f'<path d="M24 3l5.5 23h-11z" fill="{c}"/><rect x="14" y="26" width="20" height="4.5" rx="2.2" fill="{c}"/><rect x="21.8" y="30" width="4.4" height="10" fill="{c}"/><circle cx="24" cy="43" r="3.2" fill="{c}"/>',
        "solmira": f'<circle cx="24" cy="19" r="7.5" fill="{c}"/><g stroke="{c}" stroke-width="3" stroke-linecap="round"><path d="M24 5v3M12 9.5l2.2 2.2M36 9.5l-2.2 2.2M8 19h3M37 19h3"/></g><path d="M5 37c8-7 15-7 21 0s13 5 17-1" stroke="{c}" stroke-width="3.8" fill="none" stroke-linecap="round"/>',
        "ilhas": f'<g stroke="{c}" stroke-width="3.8" fill="none" stroke-linecap="round"><path d="M5 20c5-6 10-6 14 0s9 6 14 0 9-5 10-1"/><path d="M5 31c5-6 10-6 14 0s9 6 14 0 9-5 10-1"/></g><circle cx="35" cy="10" r="3.4" fill="{c}"/>',
        "brasil": f'<g fill="{c}"><path d="M24 4l3 8.6h9l-7.3 5.3 2.8 8.6L24 21.2l-7.5 5.3 2.8-8.6L12 12.6h9z"/><circle cx="12" cy="33" r="2.8"/><circle cx="36" cy="33" r="2.8"/><circle cx="24" cy="41" r="3"/><circle cx="24" cy="31" r="2"/></g>',
    }[reg]
    return f'<svg width="{tam}" height="{tam}" viewBox="0 0 48 48" aria-hidden="true" style="flex-shrink:0">{corpo}</svg>'

def icone_prisma(tam=36):
    return (f'<svg width="{tam}" height="{tam}" viewBox="0 0 40 40" aria-hidden="true"><defs><linearGradient id="ip{tam}" x1="0" y1="0" x2="1" y2="1">'
            f'<stop offset="0" stop-color="{OURO_CLARO}"/><stop offset=".55" stop-color="{OURO}"/><stop offset="1" stop-color="#B07A2A"/></linearGradient></defs>'
            f'<path d="M20 2l11 10-11 26L9 12z" fill="none" stroke="url(#ip{tam})" stroke-width="2.4" stroke-linejoin="round"/>'
            f'<path d="M9 12h22M20 2v36" stroke="url(#ip{tam})" stroke-width="1.4" opacity=".8"/></svg>')

def seta(tam=14, cor=OURO):
    return f'<svg width="{tam}" height="{tam}" viewBox="0 0 16 16" aria-hidden="true"><path d="M6 3l5 5-5 5" stroke="{cor}" stroke-width="2" fill="none" stroke-linecap="round" stroke-linejoin="round"/></svg>'

def check(tam=16, cor=VERDE):
    return f'<svg width="{tam}" height="{tam}" viewBox="0 0 16 16" aria-hidden="true"><path d="M3 8.5l3.2 3L13 4.5" stroke="{cor}" stroke-width="2.2" fill="none" stroke-linecap="round" stroke-linejoin="round"/></svg>'

def xis(tam=14, cor=VERMELHO):
    return f'<svg width="{tam}" height="{tam}" viewBox="0 0 16 16" aria-hidden="true"><path d="M4 4l8 8M12 4l-8 8" stroke="{cor}" stroke-width="2.2" stroke-linecap="round"/></svg>'

HELMET = f"""<helmet>
<link href="https://fonts.googleapis.com/css2?family=Barlow+Condensed:wght@500;600;700&amp;family=Inter:wght@400;500;600;700&amp;display=swap" rel="stylesheet">
<style>
body{{margin:0;background:{FUNDO}}}
.bc{{font-family:'Barlow Condensed',sans-serif}}
.k{{font-size:13px;letter-spacing:2.2px;text-transform:uppercase;font-weight:600;color:{SUAVE}}}
.cd{{border:1px solid {BORDA};border-radius:16px;background:linear-gradient(180deg,#141030 0%,{PAINEL} 100%);box-sizing:border-box;box-shadow:inset 0 1px 0 rgba(255,255,255,.05)}}
.bo{{padding:13px 24px;border-radius:10px;border:1px solid #FFE2A3;background:linear-gradient(180deg,#F7D58E,#D9A24A);color:#1A1205;font:700 16px Inter,sans-serif;box-shadow:0 6px 24px rgba(242,196,107,.25)}}
.b2{{padding:12px 22px;border-radius:10px;border:1px solid #4A3F86;background:#171233;color:{TEXTO};font:500 16px Inter,sans-serif}}
.chip{{display:inline-flex;align-items:center;gap:6px;padding:5px 11px;border-radius:999px;font-size:13px;font-weight:600}}
.aba{{padding:10px 16px;border:0;background:transparent;color:{SUAVE};font:600 15px Inter,sans-serif;border-bottom:2px solid transparent}}
.aba.on{{color:{OURO_CLARO};border-bottom-color:{OURO}}}
/* Movimento: entrada em cascata, brilho que varre o ouro, halo que respira, giro do troféu em 72 quadros. */
.entra{{animation:entra .7s cubic-bezier(.2,.8,.2,1) both}}
@keyframes entra{{from{{opacity:0;transform:translateY(22px) scale(.985)}}to{{opacity:1;transform:none}}}}
.entra-l{{animation:entraL .8s cubic-bezier(.2,.8,.2,1) both}}
@keyframes entraL{{from{{opacity:0;transform:translateX(-40px)}}to{{opacity:1;transform:none}}}}
.ouro{{background:linear-gradient(100deg,#B9832F 0%,{OURO} 20%,{OURO_CLARO} 38%,#FFF8E2 50%,{OURO_CLARO} 62%,{OURO} 80%,#B9832F 100%);background-size:260% 100%;-webkit-background-clip:text;background-clip:text;color:transparent;animation:varre 5s ease-in-out infinite}}
@keyframes varre{{0%,15%{{background-position:100% 0}}65%,100%{{background-position:0 0}}}}
.halo{{animation:halo 4.5s ease-in-out infinite}}
@keyframes halo{{0%,100%{{opacity:.7;transform:translate(-50%,-50%) scale(.94)}}50%{{opacity:1;transform:translate(-50%,-50%) scale(1.05)}}}}
.pulso{{animation:pulso 1.8s ease-in-out infinite}}
@keyframes pulso{{0%,100%{{box-shadow:0 0 0 0 rgba(242,196,107,.55)}}60%{{box-shadow:0 0 0 12px rgba(242,196,107,0)}}}}
.voce{{animation:voce 2.6s ease-in-out infinite}}
@keyframes voce{{0%,100%{{box-shadow:0 0 16px rgba(242,196,107,.18)}}50%{{box-shadow:0 0 34px rgba(242,196,107,.42)}}}}
.giro{{width:480px;height:640px;background-repeat:no-repeat;background-size:5760px 3840px;animation:gx .6667s steps(12) infinite,gy 4s steps(6) infinite}}
@keyframes gx{{from{{background-position-x:0}}to{{background-position-x:-5760px}}}}
@keyframes gy{{from{{background-position-y:0}}to{{background-position-y:-3840px}}}}
.traco{{stroke-dasharray:600;animation:traco 1.4s cubic-bezier(.4,0,.2,1) both}}
@keyframes traco{{from{{stroke-dashoffset:600}}to{{stroke-dashoffset:0}}}}
.cai{{animation:cai linear infinite}}
@keyframes cai{{from{{transform:translateY(-140px)}}to{{transform:translateY(1240px)}}}}
.sobe{{transition:transform .22s cubic-bezier(.2,.8,.2,1),box-shadow .22s,border-color .22s}}
.sobe:hover{{transform:translateY(-4px);border-color:{OURO}!important;box-shadow:0 14px 40px rgba(0,0,0,.45),0 0 0 1px rgba(242,196,107,.25)}}
button{{cursor:pointer;transition:transform .16s cubic-bezier(.2,.8,.2,1),filter .16s,background .16s}}
button:hover{{transform:translateY(-2px);filter:brightness(1.12)}}
button:active{{transform:translateY(0) scale(.98)}}
.aba{{transition:color .2s,border-color .3s}}
.aba:hover{{color:#FFFFFF}}
.cresce{{animation:cresce .9s cubic-bezier(.2,.8,.2,1) both;transform-origin:left center}}
@keyframes cresce{{from{{transform:scaleX(0)}}to{{transform:scaleX(1)}}}}
@keyframes gx2{{from{{background-position-x:0}}to{{background-position-x:-4224px}}}}
@keyframes gy2{{from{{background-position-y:0}}to{{background-position-y:-2820px}}}}
@keyframes brilho{{0%,100%{{opacity:.55}}50%{{opacity:1}}}}
@media (prefers-reduced-motion:reduce){{*{{animation:none!important;transition:none!important}}}}
</style>
</helmet>"""

ABAS = [("geral", "Visão geral"), ("play_in", "Play-in"), ("suica", "Fase suíça"), ("mata", "Mata-mata"),
        ("regioes", "Regiões"), ("historico", "Histórico"), ("premios", "Prêmios")]

def cabecalho(ativa, direita):
    abas = "".join(f'<button class="aba{" on" if i == ativa else ""}">{n}</button>' for i, n in ABAS)
    return f"""<header style="height:104px;flex-shrink:0;display:flex;align-items:center;gap:22px;padding:0 44px;border-bottom:1px solid {BORDA};background:linear-gradient(180deg,rgba(20,14,44,.9),rgba(7,5,15,.6));position:relative;z-index:2">
<button class="b2">‹ Central</button>
{icone_prisma(40)}
<div><div class="k" style="color:{PRISMA}">Ano 3 · degrau 3 · 20 times de 6 regiões</div><div class="bc ouro" style="font-size:46px;font-weight:700;line-height:1;letter-spacing:1px">MUNDIAL PRISMA</div></div>
<nav style="flex:1;display:flex;justify-content:center;gap:4px;align-self:flex-end">{abas}</nav>
{direita}
</header>"""

def pagina(titulo, corpo, fundo_extra=""):
    return f"""<!doctype html>
<html lang="pt-BR">
<head>
<meta charset="utf-8">
<title>{titulo}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
{HELMET}
<div style="width:1920px;height:1080px;box-sizing:border-box;display:flex;flex-direction:column;font-family:Inter,sans-serif;color:{TEXTO};position:relative;overflow:hidden;background:radial-gradient(ellipse 70% 55% at 50% 0%,#24164F 0%,#0C0820 55%,{FUNDO} 100%)">
{fundo_extra}
{corpo}
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":1920,"height":1080}}}}'>
class Component extends DCLogic {{ renderVals(){{return {{}};}} }}
</script>
</body>
</html>
"""

def gravar(nome, titulo, corpo, fundo_extra=""):
    open(SAIDA + nome + ".dc.html", "w").write(pagina(titulo, corpo, fundo_extra))
    print("gravado", nome)

def nome_time(s):
    return T[s]["n"]

# ---------------------------------------------------------------- 1. Visão geral
def hub():
    etapas = [("Play-in", "dias 288–291", "feito"), ("Fase suíça", "rodada 4 de 5", "agora"), ("Mata-mata", "quartas no dia 312", "depois"), ("Final", "MD5 · dia 320", "depois")]
    passos = ""
    for i, (n, d, st) in enumerate(etapas):
        cor = VERDE if st == "feito" else (OURO if st == "agora" else "#5A5288")
        icone = check(14) if st == "feito" else (f'<span class="pulso" style="width:10px;height:10px;border-radius:50%;background:{OURO};display:block"></span>' if st == "agora" else f'<span style="width:8px;height:8px;border-radius:50%;background:#5A5288;display:block"></span>')
        linha = "" if i == 3 else f'<div style="flex:1;height:2px;margin:0 10px;background:{"linear-gradient(90deg," + VERDE + "," + OURO + ")" if st == "feito" else "#2E2752"}"></div>'
        passos += (f'<div style="display:flex;align-items:center;gap:10px"><span style="width:30px;height:30px;border-radius:50%;border:1.5px solid {cor};display:flex;align-items:center;justify-content:center;background:#0B0819">{icone}</span>'
                   f'<div><div style="font-size:16px;font-weight:700;color:{"#FFFFFF" if st != "depois" else SUAVE}">{n}</div><div style="font-size:13px;color:{SUAVE}">{d}</div></div></div>{linha}')
    premios = [("Play-in", 15), ("Fase suíça", 30), ("Quartas", 60), ("Semifinal", 100), ("Vice", 180), ("Campeão", 350)]
    escada = ""
    for i, (f, v) in enumerate(reversed(premios)):
        idx = 5 - i
        garantido = idx == 1
        proximo = idx == 2
        largura = 34 + v / 350 * 66
        cor_barra = f"linear-gradient(90deg,#B9832F,{OURO_CLARO})" if idx == 5 else (f"linear-gradient(90deg,#3E2F7A,{PRISMA})" if idx >= 2 else "linear-gradient(90deg,#1E5F45,#5BE39A)")
        tag = (f'<span class="chip" style="background:#163A2B;color:{VERDE}">{check(12)} garantido</span>' if garantido else
               (f'<span class="chip" style="background:#2E2410;color:{OURO_CLARO}">próximo degrau</span>' if proximo else ""))
        escada += (f'<div style="display:flex;align-items:center;gap:14px;height:52px">'
                   f'<span style="width:96px;font-size:15px;color:{"#FFFFFF" if idx in (1, 2, 5) else SUAVE};font-weight:{700 if idx == 5 else 500}">{f}</span>'
                   f'<div style="flex:1;height:30px;position:relative"><div class="cresce" style="animation-delay:{.3 + i * .07:.2f}s;position:absolute;inset:0;width:{largura:.0f}%;border-radius:6px;background:{cor_barra};opacity:{1 if idx in (1, 2, 5) else .45}"></div>'
                   f'<span class="bc" style="position:absolute;left:12px;top:2px;font-size:22px;font-weight:700;color:{"#1A1205" if idx == 5 else "#FFFFFF"}">R$ {v} mil</span></div>'
                   f'<div style="width:132px;text-align:right">{tag}</div></div>')
    vivos = [("kaigen", 4, 4), ("nordhal", 4, 4), ("valtoria", 3, 4), ("solmira", 3, 4), ("ilhas", 0, 3), ("brasil", 1, 1)]
    regs = ""
    for r, v, tot in vivos:
        nome, cor = REG[r]
        barras = "".join(f'<span style="flex:1;height:8px;border-radius:3px;background:{cor if k < v else "#2A2448"}"></span>' for k in range(tot))
        regs += (f'<div style="display:flex;align-items:center;gap:12px;padding:9px 0">{emblema(r, 26)}<span style="width:120px;font-size:15px;font-weight:600">{nome}</span>'
                 f'<div style="flex:1;display:flex;gap:4px">{barras}</div><span style="width:76px;text-align:right;font-size:14px;color:{SUAVE}">{v} de {tot}</span></div>')
    direita = f'<span class="chip" style="background:#2A1F0C;color:{OURO_CLARO};border:1px solid #6B5220;padding:8px 14px"><span style="width:8px;height:8px;border-radius:50%;background:{OURO};animation:brilho 1.6s infinite"></span>Fase suíça · rodada 4 · dia 304</span>'
    corpo = cabecalho("geral", direita) + f"""
<div style="flex:1;min-height:0;display:flex;gap:28px;padding:26px 44px 30px">
 <section class="cd entra" style="flex:1;position:relative;overflow:hidden;border-color:#4A3C1E;background:#05030C">
  <img src="{ARENA}" alt="" style="position:absolute;left:30px;top:-70px;width:1700px;height:auto;opacity:.85">
  <div style="position:absolute;inset:0;background:linear-gradient(90deg,rgba(5,3,12,.96) 0%,rgba(5,3,12,.75) 42%,rgba(5,3,12,.05) 75%),linear-gradient(0deg,rgba(5,3,12,.95) 0%,rgba(5,3,12,0) 45%)"></div>
  <div class="halo" style="position:absolute;right:-240px;top:330px;width:520px;height:520px;border-radius:50%;background:radial-gradient(circle,rgba(242,196,107,.30),rgba(160,120,255,.16) 45%,transparent 70%);transform:translate(-50%,-50%)"></div>
  <div class="giro" style="position:absolute;right:40px;top:6px;background-image:url({GIRO});filter:drop-shadow(0 30px 60px rgba(160,120,255,.35))" role="img" aria-label="Troféu do Mundial girando"></div>
  <div class="entra-l" style="position:absolute;left:44px;top:40px;width:560px;animation-delay:.15s">
   <div class="k" style="color:{OURO_CLARO}">Você está no Mundial</div>
   <div class="bc" style="font-size:76px;font-weight:700;line-height:.95;margin-top:10px">A rodada 4<br>vale a vaga.</div>
   <div style="font-size:18px;line-height:1.5;color:#D8D2F5;margin-top:16px">Cobalto chega com <strong style="color:#FFFFFF">2 vitórias e 1 derrota</strong>. Vencendo esta série, está nas quartas. Perdendo, ainda joga a rodada 5.</div>
  </div>
  <div class="entra" style="position:absolute;left:28px;right:28px;bottom:200px;padding:14px 22px;border-radius:12px;background:rgba(7,5,15,.72);border:1px solid #2E2752;backdrop-filter:blur(8px);display:flex;align-items:center;animation-delay:.3s">{passos}</div>
  <div class="entra voce" style="animation-delay:.45s,0s;position:absolute;left:28px;right:28px;bottom:28px;border-radius:14px;border:1px solid #6B5220;background:linear-gradient(90deg,rgba(42,31,12,.92),rgba(20,14,40,.92));padding:22px 26px;display:flex;align-items:center;gap:24px;box-shadow:0 0 0 1px rgba(242,196,107,.08),0 20px 50px rgba(0,0,0,.5)">
   {brasao("COB", 72)}
   <div style="flex:1">
    <div style="display:flex;align-items:center;gap:10px"><span class="k" style="color:{OURO_CLARO}">Próxima série · decisiva</span><span class="chip" style="background:#3A2A0E;color:{OURO_CLARO};border:1px solid #8A6A28">MD3</span></div>
    <div style="display:flex;align-items:center;gap:16px;margin-top:8px"><span class="bc" style="font-size:40px;font-weight:700">Cobalto</span><span class="bc" style="font-size:26px;color:{SUAVE}">contra</span>{brasao("OAS", 44)}<span class="bc" style="font-size:40px;font-weight:700">Oásis Esports</span>{emblema("solmira", 26)}</div>
    <div style="font-size:15px;color:{SUAVE};margin-top:4px">Solmira joga de longe: magos e atiradores que cercam objetivos · dia 304 · amanhã</div>
   </div>
   <div style="display:flex;flex-direction:column;gap:10px"><button class="bo">Preparar a série</button><button class="b2">Relatório do olheiro</button></div>
  </div>
 </section>
 <aside style="width:640px;display:flex;flex-direction:column;gap:22px">
  <section class="cd entra" style="padding:24px 26px;animation-delay:.2s">
   <div style="display:flex;align-items:baseline;justify-content:space-between"><div class="k">Prêmios por fase</div><span style="font-size:14px;color:{SUAVE}">pago quando você cai ou vence</span></div>
   <div style="margin-top:12px">{escada}</div>
  </section>
  <section class="cd entra" style="padding:22px 26px;flex:1;animation-delay:.35s">
   <div style="display:flex;align-items:baseline;justify-content:space-between"><div class="k">Quem ainda está vivo</div><span style="font-size:14px;color:{SUAVE}">15 de 20 times</span></div>
   <div style="margin-top:8px">{regs}</div>
   <div style="margin-top:14px;padding-top:14px;border-top:1px solid #2A2450;display:flex;align-items:center;gap:12px"><span class="k" style="font-size:12px">Melhor nota</span>
    <span style="flex:1;display:flex;align-items:center;gap:8px;font-size:15px"><strong>Rexvin</strong>{brasao("COB", 20)}<span style="color:{SUAVE}">meio</span></span><span class="bc" style="font-size:24px;font-weight:700;color:{OURO_CLARO}">8,1</span></div>
  </section>
 </aside>
</div>"""
    gravar("Mundial_Hub", "Mundial: visão geral", corpo)

# ---------------------------------------------------------------- 2. Fase suíça
R = {
    1: [("0-0", False, [("COB", "MRG", 1, 0), ("TJD", "RCV", 1, 0), ("LBG", "SBA", 1, 0), ("DHS", "ESD", 0, 1), ("ADR", "FRD", 1, 0), ("OAS", "ABR", 0, 1), ("LTN", "MTF", 1, 0), ("FDV", "RNN", 0, 1)])],
    2: [("1-0", False, [("COB", "ESD", 1, 0), ("TJD", "ABR", 1, 0), ("LBG", "RNN", 1, 0), ("ADR", "LTN", 0, 1)]),
        ("0-1", False, [("MRG", "DHS", 0, 1), ("RCV", "FRD", 0, 1), ("SBA", "OAS", 0, 1), ("MTF", "FDV", 1, 0)])],
    3: [("2-0", True, [("COB", "LBG", 1, 2), ("TJD", "LTN", 2, 0)]),
        ("1-1", False, [("ESD", "DHS", 0, 1), ("ABR", "FRD", 0, 1), ("RNN", "OAS", 0, 1), ("ADR", "MTF", 1, 0)]),
        ("0-2", True, [("MRG", "SBA", 1, 2), ("RCV", "FDV", 0, 2)])],
    4: [("2-1", True, [("COB", "OAS", None, None), ("LTN", "FRD", None, None), ("DHS", "ADR", None, None)]),
        ("1-2", True, [("ESD", "SBA", None, None), ("ABR", "FDV", None, None), ("RNN", "MTF", None, None)])],
    5: [("2-2", True, [(None, None, None, None)] * 3)],
}

def cartao_serie(a, b, pa, pb, decisiva, compacto=True):
    voce = "COB" in (a, b)
    if a is None:
        return (f'<div style="height:66px;border-radius:10px;border:1px dashed #3A3266;display:flex;align-items:center;justify-content:center;font-size:14px;color:{SUAVE}">a definir</div>')
    def linha(s, p, outro):
        venceu = p is not None and p > outro
        perdeu = p is not None and p < outro
        cor = "#FFFFFF" if not perdeu else "#8D85B5"
        placar = "" if p is None else f'<span class="bc" style="font-size:20px;font-weight:700;color:{OURO_CLARO if venceu else "#8D85B5"};width:16px;text-align:right">{p}</span>'
        return (f'<div style="display:flex;align-items:center;gap:8px;height:29px">{brasao(s, 22, perdeu)}<span style="font-size:14px;font-weight:{700 if venceu else 500};color:{cor};flex:1;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">{nome_time(s)}</span>{placar}</div>')
    borda = f"1.5px solid {OURO}" if voce else (f"1px solid #5C4A20" if decisiva else f"1px solid {BORDA}")
    fundo = "linear-gradient(90deg,rgba(242,196,107,.16),rgba(20,15,44,.95))" if voce else "#120E27"
    sombra = f";box-shadow:0 0 22px rgba(242,196,107,.22)" if voce else ""
    pendente = pa is None
    rodape = f'<div style="position:absolute;right:8px;top:-9px" class="chip"><span style="background:{OURO};color:#1A1205;padding:1px 7px;border-radius:999px;font-size:11px;font-weight:800;letter-spacing:1px">VOCÊ</span></div>' if voce else ""
    pend = f'<span style="position:absolute;right:10px;top:50%;transform:translateY(-50%);font-size:12px;color:{OURO_CLARO if voce else SUAVE};font-weight:600">{"amanhã" if voce else "dia 304"}</span>' if pendente else ""
    classe = "sobe voce" if voce else "sobe"
    return f'<div class="{classe}" style="position:relative;padding:4px 10px;border-radius:10px;border:{borda};background:{fundo}{sombra}">{rodape}{linha(a, pa, pb or 0)}{linha(b, pb, pa or 0)}{pend}</div>'

def suica():
    colunas = ""
    for n in range(1, 6):
        grupos = ""
        for campanha, decisiva, series in R[n]:
            cab = (f'<div style="display:flex;align-items:center;gap:8px;margin:6px 0 8px"><span class="bc" style="font-size:22px;font-weight:700;color:{OURO_CLARO if decisiva else "#FFFFFF"}">{campanha}</span>'
                   + (f'<span class="chip" style="background:#2E2410;color:{OURO_CLARO};font-size:11px;padding:2px 8px">MD3 decisiva</span>' if decisiva else f'<span class="chip" style="background:#1B1638;color:{SUAVE};font-size:11px;padding:2px 8px">MD1</span>') + '</div>')
            cards = "".join(cartao_serie(a, b, pa, pb, decisiva) for a, b, pa, pb in series)
            grupos += f'<div style="display:flex;flex-direction:column;gap:9px;margin-bottom:12px">{cab}{cards}</div>'
        estado = {1: "jogada", 2: "jogada", 3: "jogada", 4: "agora", 5: "depois"}[n]
        tit_cor = OURO if estado == "agora" else ("#FFFFFF" if estado == "jogada" else SUAVE)
        colunas += (f'<div class="entra" style="animation-delay:{(n - 1) * .09:.2f}s;width:276px;display:flex;flex-direction:column">'
                    f'<div style="display:flex;align-items:center;justify-content:space-between;padding-bottom:10px;border-bottom:2px solid {OURO if estado == "agora" else BORDA};margin-bottom:6px">'
                    f'<span class="bc" style="font-size:26px;font-weight:700;color:{tit_cor}">Rodada {n}</span><span style="font-size:13px;color:{SUAVE}">{ {"jogada": "jogada", "agora": "dia 304", "depois": "dia 306"}[estado] }</span></div>{grupos}</div>')
    def vagas(titulo, cor, itens, total, icone):
        linhas = ""
        for campanha, s in itens:
            linhas += (f'<div style="display:flex;align-items:center;gap:10px;height:40px;padding:0 10px;border-radius:9px;background:rgba(255,255,255,.04)">{brasao(s, 24, cor == VERMELHO)}<span style="flex:1;font-size:14px;font-weight:600;color:{"#FFFFFF" if cor != VERMELHO else "#A79FCB"}">{nome_time(s)}</span>'
                       f'<span class="bc" style="font-size:18px;font-weight:700;color:{cor}">{campanha}</span></div>')
        for k in range(total - len(itens)):
            linhas += f'<div style="height:40px;border-radius:9px;border:1px dashed #352D60;display:flex;align-items:center;padding:0 12px;font-size:13px;color:#8F87BC">vaga {len(itens) + k + 1}</div>'
        return (f'<div class="cd entra" style="animation-delay:.5s;padding:16px 16px 14px;border-color:{"#6B5220" if cor == OURO else "#5A2A36"}"><div style="display:flex;align-items:center;gap:8px;margin-bottom:12px">{icone}<span class="k" style="color:{cor}">{titulo}</span>'
                f'<span style="margin-left:auto;font-size:13px;color:{SUAVE}">{len(itens)} de {total}</span></div><div style="display:flex;flex-direction:column;gap:6px">{linhas}</div></div>')
    lado = (f'<div style="width:330px;display:flex;flex-direction:column;gap:16px">'
            + vagas("Classificados", OURO, [("3-0", "LBG"), ("3-0", "TJD")], 8, check(16, OURO))
            + vagas("Eliminados", VERMELHO, [("0-3", "MRG"), ("0-3", "RCV")], 8, xis(14)) + '</div>')
    direita = f'<span class="chip" style="background:#1B1638;color:{PRISMA};border:1px solid #4A3F86;padding:8px 14px">3 vitórias classificam · 3 derrotas eliminam</span>'
    corpo = cabecalho("suica", direita) + f"""
<div style="flex:1;min-height:0;display:flex;gap:26px;padding:22px 44px 24px">
 <div style="flex:1;display:flex;gap:22px;position:relative">{colunas}</div>
 {lado}
</div>"""
    gravar("Mundial_Suica", "Mundial: fase suíça", corpo)

# ---------------------------------------------------------------- 3. Mata-mata
def serie_grande(a, b, pa, pb, titulo, data="", destaque=False, largura=300, atraso=0.0):
    def linha(s, p, o):
        venceu = p is not None and p > o
        perdeu = p is not None and p < o
        placar = "" if p is None else f'<span class="bc" style="font-size:34px;font-weight:700;color:{OURO_CLARO if venceu else "#7E76A8"}">{p}</span>'
        return (f'<div style="display:flex;align-items:center;gap:12px;padding:7px 0">{brasao(s, 40, perdeu)}'
                f'<div style="flex:1;min-width:0"><div style="font-size:17px;font-weight:{700 if not perdeu else 500};color:{"#FFFFFF" if not perdeu else "#8D85B5"};white-space:nowrap;overflow:hidden;text-overflow:ellipsis">{nome_time(s)}</div>'
                f'<div style="display:flex;align-items:center;gap:6px;font-size:12px;color:{SUAVE}">{emblema(T[s]["r"], 14)}{REG[T[s]["r"]][0]}</div></div>{placar}</div>')
    voce = "COB" in (a, b)
    borda = f"1.5px solid {OURO}" if voce else f"1px solid {BORDA}"
    sombra = "box-shadow:0 0 34px rgba(242,196,107,.25);" if voce else ""
    return (f'<div class="entra" style="width:{largura}px;animation-delay:{atraso:.2f}s"><div style="display:flex;justify-content:space-between;margin-bottom:6px"><span class="k" style="font-size:12px">{titulo}</span><span style="font-size:12px;color:{SUAVE}">{data}</span></div>'
            f'<div class="sobe{" voce" if voce else ""}" style="padding:8px 18px;border-radius:14px;border:{borda};{sombra}background:linear-gradient(180deg,#171235,#0F0B22)">{linha(a, pa, pb or 0)}<div style="height:1px;background:#2A2450"></div>{linha(b, pb, pa or 0)}</div></div>')

def mata():
    esq = f'<div style="display:flex;flex-direction:column;gap:120px">{serie_grande("TJD", "ESD", 3, 0, "Quartas 1", "3-0 × 3-2", atraso=.05)}{serie_grande("COB", "OAS", 3, 2, "Quartas 2", "3-1 × 3-2", atraso=.12)}</div>'
    dir_ = f'<div style="display:flex;flex-direction:column;gap:120px">{serie_grande("LBG", "FRD", 3, 1, "Quartas 3", "3-0 × 3-2", atraso=.05)}{serie_grande("LTN", "ADR", 1, 3, "Quartas 4", "3-1 × 3-1", atraso=.12)}</div>'
    semi_e = serie_grande("TJD", "COB", 2, 3, "Semifinal 1", "dia 316", atraso=.35)
    semi_d = serie_grande("LBG", "ADR", 3, 1, "Semifinal 2", "dia 317", atraso=.35)
    def ligacao(espelho):
        t = "scaleX(-1)" if espelho else "none"
        return (f'<svg width="44" height="420" viewBox="0 0 60 420" preserveAspectRatio="none" style="transform:{t}" aria-hidden="true"><path class="traco" style="animation-delay:.25s" d="M0 92H30V328H0M30 210H60" stroke="#6A5CB8" stroke-width="2" fill="none" stroke-linecap="round" stroke-linejoin="round"/></svg>')
    final = f"""<div style="width:500px;display:flex;flex-direction:column;align-items:center">
  <div style="position:relative;width:420px;height:470px;margin-bottom:-40px">
   <div class="halo" style="position:absolute;left:50%;top:52%;width:420px;height:420px;transform:translate(-50%,-50%);border-radius:50%;background:radial-gradient(circle,rgba(242,196,107,.28),rgba(160,120,255,.12) 45%,transparent 70%)"></div>
   <div class="giro" style="position:relative;margin:0 auto;width:352px;height:470px;background-size:4224px 2820px;background-image:url({GIRO});animation-name:gx2,gy2" role="img" aria-label="Troféu do Mundial girando"></div>
  </div>
  <div class="k" style="color:{OURO_CLARO};position:relative">Grande final · MD5 com fearless</div>
  <div class="entra voce" style="animation-delay:.55s,0s;margin-top:10px;width:500px;padding:16px 22px;border-radius:16px;border:1.5px solid {OURO};background:linear-gradient(180deg,rgba(58,42,14,.9),rgba(16,12,34,.95));box-shadow:0 0 50px rgba(242,196,107,.25);display:flex;align-items:center;gap:16px;position:relative">
   {brasao("COB", 64)}<div style="flex:1"><div class="bc" style="font-size:30px;font-weight:700;line-height:1">Cobalto</div><div style="font-size:13px;color:{SUAVE};margin-top:3px;white-space:nowrap">Brasil · 3-1 na suíça</div></div>
   <div style="text-align:center"><div class="bc ouro" style="font-size:34px;font-weight:700">×</div><div style="font-size:12px;color:{OURO_CLARO};font-weight:600;white-space:nowrap">dia 320</div></div>
   <div style="flex:1;text-align:right"><div class="bc" style="font-size:30px;font-weight:700;line-height:1;white-space:nowrap">Lobos de Gelo</div><div style="font-size:13px;color:{SUAVE};margin-top:3px">Nordhal · 3-0 na suíça</div></div>{brasao("LBG", 64)}
  </div>
  <div style="display:flex;gap:12px;margin-top:18px;position:relative"><button class="bo">Preparar a final</button><button class="b2">Campanha dos dois</button></div>
 </div>"""
    direita = f'<span class="chip" style="background:#2A1F0C;color:{OURO_CLARO};border:1px solid #6B5220;padding:8px 14px">Chave fixa pela campanha na suíça · MD5</span>'
    corpo = cabecalho("mata", direita) + f"""
<div style="flex:1;min-height:0;display:flex;align-items:center;justify-content:center;gap:0;padding:10px 30px 20px">
 {esq}{ligacao(False)}<div style="display:flex;flex-direction:column;justify-content:center">{semi_e}</div>
 <div style="width:22px"></div>{final}<div style="width:22px"></div>
 <div style="display:flex;flex-direction:column;justify-content:center">{semi_d}</div>{ligacao(True)}{dir_}
</div>"""
    fundo = f'<img src="{ARENA}" alt="" style="position:absolute;inset:0;width:100%;height:100%;object-fit:cover;opacity:.32"><div style="position:absolute;inset:0;background:radial-gradient(ellipse 50% 60% at 50% 50%,rgba(7,5,15,.2),rgba(7,5,15,.92))"></div>'
    gravar("Mundial_MataMata", "Mundial: mata-mata", corpo, fundo)

# ---------------------------------------------------------------- 4. Play-in
def mini(a, b, pa, pb, titulo, nota, cor_nota):
    def linha(s, p, o):
        perdeu = p < o
        return (f'<div style="display:flex;align-items:center;gap:10px;height:36px">{brasao(s, 28, perdeu)}<span style="flex:1;font-size:15px;font-weight:{500 if perdeu else 700};color:{"#8D85B5" if perdeu else "#FFFFFF"}">{nome_time(s)}</span>'
                f'<span class="bc" style="font-size:24px;font-weight:700;color:{"#7E76A8" if perdeu else OURO_CLARO}">{p}</span></div>')
    return (f'<div style="width:300px"><div style="display:flex;justify-content:space-between;margin-bottom:6px"><span class="k" style="font-size:12px">{titulo}</span><span style="font-size:12px;font-weight:600;color:{cor_nota}">{nota}</span></div>'
            f'<div style="padding:6px 14px;border-radius:12px;border:1px solid {BORDA};background:#120E27">{linha(a, pa, pb)}{linha(b, pb, pa)}</div></div>')

def grupo(letra, ab1, ab2, venc, perd, dec, classif, elim, atraso=0.0):
    fluxo = f"""<svg width="70" height="300" viewBox="0 0 70 300" aria-hidden="true"><path class="traco" style="animation-delay:.3s" d="M0 52H35V248H0" stroke="#6A5CB8" stroke-width="2" fill="none"/><path class="traco" style="animation-delay:.6s" d="M35 70H70" stroke="{VERDE}" stroke-width="2"/><path class="traco" style="animation-delay:.6s" d="M35 230H70" stroke="{VERMELHO}" stroke-width="2" stroke-dasharray="5 4"/></svg>"""
    fluxo2 = f"""<svg width="60" height="300" viewBox="0 0 60 300" aria-hidden="true"><path class="traco" style="animation-delay:.8s" d="M0 70H30V150H60" stroke="{VERMELHO}" stroke-width="2" stroke-dasharray="5 4" fill="none"/><path class="traco" style="animation-delay:.8s" d="M0 230H30V150" stroke="{VERDE}" stroke-width="2" fill="none"/></svg>"""
    def pessoa(s, ok, rot):
        cor = OURO if ok else VERMELHO
        return (f'<div style="display:flex;align-items:center;gap:10px;height:46px;padding:0 12px;border-radius:10px;border:1px solid {"#6B5220" if ok else "#5A2A36"};background:{"rgba(242,196,107,.10)" if ok else "rgba(255,122,134,.06)"}">'
                f'{brasao(s, 28, not ok)}<span style="flex:1;font-size:15px;font-weight:600;color:{"#FFFFFF" if ok else "#A79FCB"}">{nome_time(s)}</span>{check(16, OURO) if ok else xis(14)}<span style="font-size:12px;color:{cor};font-weight:600">{rot}</span></div>')
    res = "".join(pessoa(s, True, r) for s, r in classif) + '<div style="height:10px"></div>' + "".join(pessoa(s, False, r) for s, r in elim)
    return f"""<section class="cd entra" style="animation-delay:{atraso}s;flex:1;padding:22px 26px;display:flex;align-items:center;justify-content:center;gap:0">
 <div style="width:66px;align-self:stretch;display:flex;flex-direction:column;align-items:center;justify-content:center;border-right:1px solid {BORDA};margin-right:22px"><span class="k" style="font-size:11px">Grupo</span><span class="bc ouro" style="font-size:64px;font-weight:700;line-height:1">{letra}</span></div>
 <div style="display:flex;flex-direction:column;gap:40px">{mini(*ab1, "Abertura", "", SUAVE)}{mini(*ab2, "Abertura", "", SUAVE)}</div>
 {fluxo}
 <div style="display:flex;flex-direction:column;gap:40px">{mini(*venc, "Vencedores", "quem vence passa", VERDE)}{mini(*perd, "Perdedores", "quem perde cai", VERMELHO)}</div>
 {fluxo2}
 {mini(*dec, "Decisiva", "vale a última vaga", OURO_CLARO)}
 <div style="width:40px"></div>
 <div style="width:330px;display:flex;flex-direction:column;gap:8px">{res}</div>
</section>"""

def playin():
    ga = grupo("A", ("RNN", "LGA", 2, 0), ("ABR", "CRP", 2, 1), ("RNN", "ABR", 2, 1), ("CRP", "LGA", 2, 0), ("ABR", "CRP", 2, 1),
               [("RNN", "2-0"), ("ABR", "2-1")], [("CRP", "1-2"), ("LGA", "0-2")])
    gb = grupo("B", ("SBA", "TDN", 2, 1), ("MRG", "DDS", 2, 0), ("MRG", "SBA", 2, 1), ("DDS", "TDN", 2, 1), ("SBA", "DDS", 2, 0),
               [("MRG", "2-0"), ("SBA", "2-1")], [("DDS", "1-2"), ("TDN", "0-2")], atraso=.18)
    direita = f'<span class="chip" style="background:#163A2B;color:{VERDE};border:1px solid #2A6B4E;padding:8px 14px">{check(14)} Encerrado · 4 vagas na fase suíça</span>'
    corpo = cabecalho("play_in", direita) + f"""
<div style="flex:1;min-height:0;display:flex;flex-direction:column;gap:20px;padding:22px 44px 26px">
 <div style="display:flex;align-items:center;gap:18px"><div class="bc" style="font-size:30px;font-weight:700">Dupla eliminação em MD3</div><span style="font-size:16px;color:{SUAVE}">Duas vitórias levam à fase suíça; duas derrotas mandam para casa.</span>
 <span style="margin-left:auto;display:flex;align-items:center;gap:10px;font-size:15px;color:{SUAVE}">{brasao("COB", 28)}Cobalto, campeão da Nacional, entrou direto na fase suíça</span></div>
 {ga}{gb}
</div>"""
    gravar("Mundial_PlayIn", "Mundial: play-in", corpo)

# ---------------------------------------------------------------- 5. Regiões
INFO = {
    "kaigen": ("Forte", "3 na suíça · 1 no play-in", "Macro paciente: controla o mapa, cede o começo e vence no fim do jogo.", ["TJD", "LTN", "DHS", "RNN"], [], "Campeã no ano 1"),
    "nordhal": ("Forte", "3 na suíça · 1 no play-in", "Lutas em grupo: tanques e lutadores que forçam o confronto em todo objetivo.", ["LBG", "FRD", "MTF", "ABR"], [], "Campeã no ano 2"),
    "valtoria": ("Média", "2 na suíça · 2 no play-in", "Caçadas: assassinos e um caçador que invade a selva desde o primeiro minuto.", ["ADR", "FDV", "SBA", "CRP"], ["CRP"], "Semifinal no ano 2"),
    "solmira": ("Média", "2 na suíça · 2 no play-in", "Desgaste de longe: magos e atiradores que cercam objetivos sem entrar na luta.", ["OAS", "ESD", "MRG", "DDS"], ["DDS", "MRG"], "Quartas nos anos 1 e 2"),
    "ilhas": ("Fraca", "1 na suíça · 2 no play-in", "Imprevisível: campeões difíceis e escolhas que ninguém espera.", ["RCV", "TDN", "LGA"], ["RCV", "TDN", "LGA"], "Ainda sem mata-mata"),
    "brasil": ("Sua região", "1 vaga direta na suíça", "Manda só o campeão da Nacional na etapa 2. Este ano, você.", ["COB"], [], "Estreia no ano 3"),
}

def regioes():
    cards = ""
    for i, (r, (nivel, vagas, estilo, times, fora, marca)) in enumerate(INFO.items()):
        nome, cor = REG[r]
        sua = r == "brasil"
        lista = "".join(f'<div style="display:flex;flex-direction:column;align-items:center;gap:6px;width:74px">{brasao(s, 46, s in fora)}<span style="font-size:12px;font-weight:600;color:{"#8D85B5" if s in fora else "#FFFFFF"}">{s}</span></div>' for s in times)
        nivel_cor = {"Forte": "#FFB4A0", "Média": OURO_CLARO, "Fraca": "#A9E8C8", "Sua região": "#BFF5D6"}[nivel]
        vivos = len(times) - len(fora)
        cards += f"""<section class="cd entra sobe" style="animation-delay:{i * .07:.2f}s;width:588px;height:404px;position:relative;overflow:hidden;padding:0;border-color:{cor}55{";box-shadow:0 0 0 1.5px " + cor + ",0 0 40px " + cor + "33" if sua else ""}">
 <div style="position:absolute;right:-50px;top:-60px;opacity:.10">{emblema(r, 300)}</div>
 <div style="height:6px;background:linear-gradient(90deg,{cor},transparent)"></div>
 <div style="padding:22px 26px;position:relative">
  <div style="display:flex;align-items:center;gap:16px">
   <div style="width:72px;height:72px;border-radius:18px;background:radial-gradient(circle at 30% 25%,{cor}40,#0C0920 70%);border:1px solid {cor}66;display:flex;align-items:center;justify-content:center">{emblema(r, 46)}</div>
   <div style="flex:1"><div class="bc" style="font-size:40px;font-weight:700;line-height:1;color:#FFFFFF">{nome}</div><div style="font-size:14px;color:{SUAVE};margin-top:4px">{vagas}</div></div>
   <span class="chip" style="background:#1B1638;color:{nivel_cor};border:1px solid {cor}55">{nivel}</span>
  </div>
  <div style="font-size:16px;line-height:1.5;color:#DAD4F7;margin-top:18px;min-height:48px">{estilo}</div>
  <div style="display:flex;gap:10px;margin-top:18px">{lista}</div>
  <div style="position:absolute;left:26px;right:26px;top:330px;display:flex;justify-content:space-between;align-items:center;padding-top:14px;border-top:1px solid #2A2450">
   <span style="font-size:14px;color:{SUAVE}">{marca}</span>
   <span style="font-size:14px;font-weight:600;color:{cor if vivos else VERMELHO}">{f"{vivos} vivo" + ("s" if vivos > 1 else "") if vivos else "todos eliminados"}</span>
  </div>
 </div>
</section>"""
    direita = f'<span class="chip" style="background:#1B1638;color:{PRISMA};border:1px solid #4A3F86;padding:8px 14px">Estilo de cada região, sem número de força</span>'
    corpo = cabecalho("regioes", direita) + f"""
<div style="flex:1;min-height:0;display:flex;flex-wrap:wrap;gap:24px;align-content:center;justify-content:center;padding:22px 44px 26px">{cards}</div>"""
    gravar("Mundial_Regioes", "Mundial: regiões", corpo)

# ---------------------------------------------------------------- 6. Campeão
def campeao():
    import random
    random.seed(3)
    confete = ""
    for i in range(90):
        x = random.uniform(0, 1920)
        y = random.uniform(0, 1080)
        cor = random.choice([OURO, OURO_CLARO, PRISMA, "#FFFFFF", "#9FE7FF"])
        dur = random.uniform(5.5, 11)
        y0 = y - 1080
        giro = random.uniform(1.6, 4)
        confete += (f'<g class="cai" style="animation-duration:{dur:.1f}s;animation-delay:-{random.uniform(0, dur):.1f}s"><g transform="translate({x:.0f} {y0 + 1080:.0f})"><rect x="-4" y="-8" width="{random.uniform(4, 10):.1f}" height="{random.uniform(10, 22):.1f}" rx="1.5" fill="{cor}" opacity="{random.uniform(.35, .9):.2f}">'
                    f'<animateTransform attributeName="transform" type="rotate" from="{random.uniform(0, 180):.0f}" to="{random.uniform(360, 540):.0f}" dur="{giro:.1f}s" repeatCount="indefinite"/></rect></g></g>')
    fundo = (f'<img src="{ARENA}" alt="" style="position:absolute;inset:0;width:100%;height:100%;object-fit:cover;opacity:.9">'
             f'<div style="position:absolute;inset:0;background:radial-gradient(ellipse 34% 60% at 50% 48%,rgba(255,214,140,.30),transparent 70%),linear-gradient(90deg,rgba(5,3,12,.92) 0%,rgba(5,3,12,.35) 34%,rgba(5,3,12,.35) 66%,rgba(5,3,12,.92) 100%),linear-gradient(0deg,rgba(5,3,12,.95),transparent 40%)"></div>'
             f'<svg width="1920" height="1080" style="position:absolute;inset:0" aria-hidden="true">{confete}</svg>')
    corpo = f"""
<div style="position:relative;flex:1;display:flex;align-items:center;padding:0 90px">
 <div class="entra-l" style="width:620px;animation-delay:.35s">
  <div style="display:flex;align-items:center;gap:12px">{icone_prisma(34)}<span class="k" style="color:{OURO_CLARO};font-size:15px">Mundial Prisma · ano 3</span></div>
  <div class="bc ouro" style="font-size:132px;font-weight:700;line-height:.86;margin-top:18px;letter-spacing:1px">CAMPEÃO<br>MUNDIAL</div>
  <div style="display:flex;align-items:center;gap:20px;margin-top:30px">{brasao("COB", 104)}<div><div class="bc" style="font-size:58px;font-weight:700;line-height:1">Cobalto</div><div style="display:flex;align-items:center;gap:8px;font-size:17px;color:#DAD4F7;margin-top:6px">{emblema("brasil", 20)}Primeiro título mundial do Brasil</div></div></div>
  <div style="margin-top:28px;display:flex;align-items:center;gap:14px;padding:14px 18px;border-radius:12px;background:rgba(16,12,34,.8);border:1px solid {BORDA};width:fit-content">
   <span class="k">Final</span><span style="font-size:18px">Cobalto <strong class="bc" style="font-size:26px;color:{OURO_CLARO}">3–1</strong> Lobos de Gelo</span>{brasao("LBG", 28)}
  </div>
 </div>
 <div style="flex:1;display:flex;justify-content:center;position:relative;height:1000px">
  <div class="halo" style="position:absolute;left:50%;top:50%;width:620px;height:620px;transform:translate(-50%,-50%);border-radius:50%;background:radial-gradient(circle,rgba(255,220,150,.35),rgba(170,130,255,.14) 45%,transparent 70%)"></div>
  <img class="entra" src="{TROFEU}" alt="Troféu do Mundial" style="animation-duration:1.1s;position:relative;height:940px;margin-top:40px;filter:drop-shadow(0 40px 80px rgba(0,0,0,.6))">
 </div>
 <div class="entra" style="width:440px;display:flex;flex-direction:column;gap:18px;animation-delay:.6s">
  <section class="cd" style="padding:22px 24px;border-color:#6B5220;background:linear-gradient(180deg,rgba(58,42,14,.85),rgba(16,12,34,.92))">
   <div class="k" style="color:{OURO_CLARO}">MVP do Mundial</div>
   <div style="display:flex;align-items:center;gap:16px;margin-top:14px">
    <div style="width:84px;height:84px;border-radius:16px;background:linear-gradient(180deg,#2B2458,#141030);border:1px solid {OURO};display:flex;align-items:flex-end;justify-content:center;overflow:hidden"><svg width="70" height="74" viewBox="0 0 70 74" aria-hidden="true"><circle cx="35" cy="26" r="15" fill="#4A4280"/><path d="M6 74c2-18 14-27 29-27s27 9 29 27z" fill="#4A4280"/></svg></div>
    <div><div class="bc" style="font-size:36px;font-weight:700;line-height:1">Rexvin</div><div style="font-size:14px;color:{SUAVE};margin-top:4px">Meio · Cobalto · retrato real do jogador</div></div>
   </div>
   <div style="display:flex;gap:10px;margin-top:16px">
    <div style="flex:1;padding:10px;border-radius:10px;background:rgba(0,0,0,.25);text-align:center"><div class="bc" style="font-size:30px;font-weight:700;color:{OURO_CLARO}">8,4</div><div style="font-size:12px;color:{SUAVE}">nota média</div></div>
    <div style="flex:1;padding:10px;border-radius:10px;background:rgba(0,0,0,.25);text-align:center"><div class="bc" style="font-size:30px;font-weight:700">6</div><div style="font-size:12px;color:{SUAVE}">destaques</div></div>
    <div style="flex:1;padding:10px;border-radius:10px;background:rgba(0,0,0,.25);text-align:center"><div class="bc" style="font-size:30px;font-weight:700">14</div><div style="font-size:12px;color:{SUAVE}">jogos</div></div>
   </div>
  </section>
  <section class="cd" style="padding:20px 24px;background:rgba(16,12,34,.88)">
   <div class="k">O que muda no clube</div>
   <div style="display:flex;justify-content:space-between;align-items:baseline;margin-top:12px"><span style="font-size:16px">Prêmio do Mundial</span><span class="bc" style="font-size:32px;font-weight:700;color:{VERDE}">+ R$ 350 mil</span></div>
   <div style="display:flex;justify-content:space-between;margin-top:8px;font-size:16px"><span>Fãs</span><span style="font-weight:700;color:{VERDE}">+30% no mês</span></div>
   <div style="display:flex;justify-content:space-between;margin-top:8px;font-size:16px"><span>Reputação</span><span style="font-weight:700;color:{VERDE}">sobe muito</span></div>
   <div style="font-size:13px;color:{SUAVE};margin-top:10px;line-height:1.45">Patrocinadores e convites melhores chegam nas próximas semanas.</div>
  </section>
  <div style="display:flex;gap:10px"><button class="b2" style="flex:1">Ver a final</button><button class="b2" style="flex:1">Seleção</button></div>
  <button class="bo" style="font-size:18px;padding:16px">Continuar</button>
 </div>
</div>"""
    gravar("Mundial_Campeao", "Mundial: campeão", corpo, fundo)

# ---------------------------------------------------------------- 7. Histórico
def historico():
    anos = [(1, "TJD", "LBG", "3–2", "Hayato", "TJD", "Não foi"), (2, "LBG", "ADR", "3–1", "Ulfrik", "LBG", "Não foi"), (3, "COB", "LBG", "3–1", "Rexvin", "COB", "Campeão")]
    cards = ""
    for i, (ano, c, v, placar, mvp, mvp_t, voce) in enumerate(anos):
        r = T[c]["r"]
        cor = REG[r][1]
        e_voce = voce == "Campeão"
        cards += f"""<section class="cd entra sobe" style="animation-delay:{i * .1:.1f}s;width:430px;height:720px;position:relative;overflow:hidden;padding:0;{"border:1.5px solid " + OURO + ";box-shadow:0 0 40px rgba(242,196,107,.22)" if e_voce else ""}">
 <div style="position:absolute;inset:0;background:radial-gradient(ellipse 80% 45% at 50% 30%,{cor}2E,transparent 70%)"></div>
 <div style="position:relative;padding:22px 26px 0;display:flex;justify-content:space-between;align-items:center"><span class="bc ouro" style="font-size:42px;font-weight:700">Ano {ano}</span>
 <span class="chip" style="background:{"#3A2A0E" if e_voce else "#1B1638"};color:{OURO_CLARO if e_voce else SUAVE};border:1px solid {"#8A6A28" if e_voce else "#3A3266"}">Você: {voce}</span></div>
 <img src="{TROFEU}" alt="" style="position:relative;display:block;margin:0 auto;height:300px">
 <div style="position:relative;padding:0 26px;text-align:center">
  <div style="display:flex;justify-content:center">{brasao(c, 76)}</div>
  <div class="bc" style="font-size:40px;font-weight:700;margin-top:8px;line-height:1">{nome_time(c)}</div>
  <div style="display:inline-flex;align-items:center;gap:8px;font-size:15px;color:{SUAVE};margin-top:6px">{emblema(r, 18)}{REG[r][0]}</div>
 </div>
 <div style="position:absolute;left:26px;right:26px;bottom:24px;display:flex;flex-direction:column;gap:10px">
  <div style="display:flex;justify-content:space-between;font-size:15px;padding:10px 0;border-top:1px solid #2A2450"><span style="color:{SUAVE}">Final</span><span>{placar} sobre <strong>{nome_time(v)}</strong></span></div>
  <div style="display:flex;justify-content:space-between;font-size:15px"><span style="color:{SUAVE}">MVP</span><span style="display:flex;align-items:center;gap:8px"><strong>{mvp}</strong>{brasao(mvp_t, 20)}</span></div>
  <button class="b2" style="margin-top:6px">Seleção do Mundial</button>
 </div>
</section>"""
    titulos = [("kaigen", 1), ("nordhal", 1), ("brasil", 1), ("valtoria", 0), ("solmira", 0), ("ilhas", 0)]
    barras = "".join(f'<div style="display:flex;align-items:center;gap:12px;height:44px">{emblema(r, 24)}<span style="width:118px;font-size:15px">{REG[r][0]}</span>'
                     f'<div style="flex:1;display:flex;gap:6px">{"".join(f"<span style=\"width:34px;height:22px;border-radius:5px;background:{REG[r][1]}\"></span>" for _ in range(n))}</div>'
                     f'<span class="bc" style="font-size:22px;font-weight:700;color:{"#FFFFFF" if n else "#7E76A8"}">{n}</span></div>' for r, n in titulos)
    lado = f"""<aside style="width:430px;display:flex;flex-direction:column;gap:22px">
 <section class="cd" style="padding:22px 24px"><div class="k">Títulos por região</div><div style="margin-top:10px">{barras}</div></section>
 <section class="cd" style="padding:22px 24px;flex:1">
  <div class="k">Sua história no Mundial</div>
  <div style="display:flex;gap:12px;margin-top:16px">
   <div style="flex:1;padding:14px;border-radius:12px;background:rgba(255,255,255,.04);text-align:center"><div class="bc ouro" style="font-size:44px;font-weight:700">1</div><div style="font-size:13px;color:{SUAVE}">título</div></div>
   <div style="flex:1;padding:14px;border-radius:12px;background:rgba(255,255,255,.04);text-align:center"><div class="bc" style="font-size:44px;font-weight:700">1</div><div style="font-size:13px;color:{SUAVE}">participação</div></div>
   <div style="flex:1;padding:14px;border-radius:12px;background:rgba(255,255,255,.04);text-align:center"><div class="bc" style="font-size:44px;font-weight:700">6–1</div><div style="font-size:13px;color:{SUAVE}">em séries</div></div>
  </div>
  <div style="font-size:15px;line-height:1.55;color:#DAD4F7;margin-top:18px">Campeão na estreia, no ano 3, vencendo Tigres de Jade e Lobos de Gelo, os dois últimos campeões.</div>
 </section>
</aside>"""
    direita = f'<span class="chip" style="background:#1B1638;color:{PRISMA};border:1px solid #4A3F86;padding:8px 14px">3 edições</span>'
    corpo = cabecalho("historico", direita) + f"""
<div style="flex:1;min-height:0;display:flex;gap:26px;padding:26px 44px;align-items:center">
 <div style="flex:1;display:flex;gap:24px;justify-content:center">{cards}</div>{lado}
</div>"""
    gravar("Mundial_Historico", "Mundial: histórico", corpo)

hub(); suica(); mata(); playin(); regioes(); campeao(); historico()
