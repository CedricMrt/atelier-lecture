"""Fabrique le petit site public (GitHub Pages) : page d'accueil + politique de confidentialité.

Usage (depuis la racine du dépôt) :
    python android/store/site/build_site.py SORTIE

SORTIE reçoit : index.html, confidentialite.html, logo.png, favicon.png, apple-touch-icon.png,
.nojekyll, un dossier captures/ (6 captures de jeu optimisées), un dossier fonts/ (Fredoka + licence)
et les fichiers de vérification Google (google*.html).

Pour publier l'application : renseigner PLAY_STORE_URL ci-dessous le jour de la mise en ligne.
Tant qu'il est vide, les boutons affichent « Bientôt sur Google Play », sans lien.
Nécessite le module Python « markdown » (pip install markdown) ; les images sont optimisées avec
Pillow s'il est présent, sinon elles sont copiées telles quelles.
"""
import html
import re
import shutil
import sys
from pathlib import Path

import markdown

HERE = Path(__file__).resolve().parent
STORE = HERE.parent
ANDROID = STORE.parent
OUT = Path(sys.argv[1])

NAME = "Lettres en Quête"
EDITOR = "Atelier_lecture"
EMAIL = "atelierlecture11@gmail.com"
SITE_URL = "https://cedricmrt.github.io/atelier-lecture/"

# Adresse de la fiche Google Play, à remplir le jour de la publication.
# Exemple : "https://play.google.com/store/apps/details?id=io.github.cedricmrt.lettresenquete"
PLAY_STORE_URL = ""

# Lien de soutien (Liberapay) : le bloc « Soutenir le projet » n'apparaît sur le site que lorsque
# cette adresse est renseignée. Le widget JavaScript de Liberapay n'est volontairement pas utilisé :
# le site n'appelle aucun service extérieur. Laisser vide pour masquer le bloc.
DONATION_URL = "https://liberapay.com/11zerocool/donate"

META_DESC = "Six jeux de lecture pour les enfants de 5 à 8 ans : écouter les sons, repérer les lettres, construire des mots. Sans compte, sans achat pour jouer."

# Les six jeux, dans l'ordre de la page. « capture » = nom du fichier dans assets/images/captures/.
GAMES = [
    {
        "capture": "volcan",
        "title": "Le pont du volcan",
        "tag": "Lettres",
        "color": "#e0571a",
        "text": "Écoute le mot, touche les bonnes lettres dans l'ordre et traverse la lave sans tomber.",
    },
    {
        "capture": "dedans",
        "title": "Dedans ou pas ?",
        "tag": "Mémoire visuelle",
        "color": "#408cd9",
        "text": "Une suite de lettres clignote un court instant : la lettre proposée y était-elle ?",
    },
    {
        "capture": "fantomes",
        "title": "La chasse aux fantômes",
        "tag": "Sons et syllabes",
        "color": "#7350b3",
        "text": "Écoute une syllabe, un son ou une position dans le mot, et touche le bon fantôme.",
    },
    {
        "capture": "mots-meles",
        "title": "Les mots mêlés",
        "tag": "Mots",
        "color": "#339e73",
        "text": "Retrouve les mots cachés dans la grille, comme sur une carte au trésor.",
    },
    {
        "capture": "castors",
        "title": "Le pont des castors",
        "tag": "Syllabes",
        "color": "#9e6b38",
        "text": "Complète le mot avec le bon groupe de lettres, puis traverses le pont en buggy.",
    },
    {
        "capture": "rythme",
        "title": "La course au rythme",
        "tag": "Rythme",
        "color": "#d94c8c",
        "text": "Écoute le mot et saute, au doigt ou en inclinant la tablette, pour attraper la bonne bulle.",
    },
]

STEPS = [
    ("Choisis ton personnage", "Mage, chevalier, pirate… chaque enfant crée son joueur et l'habille avec les étoiles gagnées."),
    ("Écoute et touche", "La consigne, le mot ou la syllabe sont dits à voix haute : pas besoin de savoir lire pour jouer."),
    ("Progresse à ton rythme", "Trois niveaux par jeu s'adaptent aux réussites, et l'aide arrive quand l'enfant hésite."),
]

PARENTS = [
    ("Aucun compte", "Pas d'e-mail, pas de mot de passe, pas d'inscription. On ouvre et on joue."),
    ("Tout reste sur l'appareil", "Prénoms et progrès sont enregistrés sur la tablette, jamais envoyés à l'éditeur."),
    ("Des pubs maîtrisées", "Jamais au lancement, jamais en plein jeu, jamais personnalisées. Et aucune pub du tout si l'application est publiée sans."),
    ("Un accès protégé pour les grands", "Supprimer un joueur ou gérer les profils demande de répondre à une petite question d'adulte."),
]

FAQ = [
    ("L'application est-elle gratuite ?",
     "Oui. Rien ne s'achète pour jouer : les étoiles de la boutique se gagnent uniquement en jouant. Un adulte peut, s'il le souhaite, laisser un pourboire depuis l'application ; cela ne débloque aucun contenu."),
    ("Faut-il une connexion Internet ?",
     "Non. Tous les jeux, les voix et la progression fonctionnent hors ligne. Seules les publicités, si elles sont activées, ont besoin d'une connexion."),
    ("Y a-t-il de la publicité ?",
     "Des publicités peuvent apparaître avant certaines parties, jamais pendant. Elles sont adaptées au public enfant, non personnalisées, et limitées à une partie sur quatre."),
    ("Sur quels appareils ?",
     "Une tablette ou un téléphone Android, en mode paysage. L'application est pensée pour les écrans d'entrée de gamme."),
    ("Plusieurs enfants sur la même tablette ?",
     "Oui : jusqu'à 12 joueurs, chacun avec son personnage et sa progression. Pratique pour les frères et sœurs ou une classe."),
]

CSS = """
*,*::before,*::after{box-sizing:border-box}
html{-webkit-text-size-adjust:100%;scroll-behavior:smooth}
body{margin:0;background:var(--bg);color:var(--ink);font-family:var(--font);font-size:18px;line-height:1.65;-webkit-font-smoothing:antialiased}
img{max-width:100%}
:root{
 --bg:#eef9fe;--ink:#0f2438;--muted:#4b6478;--line:#cfe4ef;--card:#fff;
 --accent:#e8541a;--sun:#ffb03a;
 --shadow:0 22px 48px rgba(8,42,70,.14);--shadow-sm:0 10px 24px rgba(8,42,70,.10);
 --radius:26px;
 --font:"Fredoka",-apple-system,BlinkMacSystemFont,"Segoe UI",system-ui,Roboto,sans-serif;
}
@media (prefers-color-scheme:dark){
 :root{--bg:#071624;--ink:#e9f4fb;--muted:#a3bccc;--line:#1f3d55;--card:#0e2437;
  --accent:#ff8a3d;--sun:#ffc25e;
  --shadow:0 22px 48px rgba(0,0,0,.45);--shadow-sm:0 10px 24px rgba(0,0,0,.35)}
}
@font-face{font-family:"Fredoka";font-weight:400;font-style:normal;font-display:swap;src:url("fonts/Fredoka-Medium.ttf") format("truetype")}
@font-face{font-family:"Fredoka";font-weight:700;font-style:normal;font-display:swap;src:url("fonts/Fredoka-Bold.ttf") format("truetype")}
a{color:var(--accent)}
.wrap{width:min(1080px,100% - 40px);margin-inline:auto}
:where(a,summary,.play):focus-visible{outline:3px solid var(--accent);outline-offset:3px;border-radius:10px}

/* En-tête */
.announce{background:linear-gradient(90deg,#e8541a,#ff9a3d);color:#fff;text-align:center;font-size:.93rem;padding:9px 16px}
.announce a{color:#fff}
.site-header{position:sticky;top:0;z-index:50;backdrop-filter:blur(12px) saturate(150%);background:rgba(238,249,254,.88);border-bottom:1px solid rgba(0,69,122,.10)}
@media (prefers-color-scheme:dark){.site-header{background:rgba(7,22,36,.88);border-bottom-color:rgba(255,255,255,.08)}}
.site-header .inner{display:flex;align-items:center;gap:16px;padding:10px 0}
.brand{display:flex;align-items:center;gap:10px;text-decoration:none;color:var(--ink);font-weight:700;font-size:1.12rem;white-space:nowrap}
.brand img{width:42px;height:42px;object-fit:contain}
nav.main{margin-left:auto;display:flex;gap:24px;font-size:.97rem}
nav.main a{color:var(--muted);text-decoration:none}
nav.main a:hover{color:var(--accent)}
.header-cta{margin-left:8px}

/* Boutons */
.btn{display:inline-flex;align-items:center;gap:10px;padding:13px 22px;border-radius:999px;border:2px solid transparent;text-decoration:none;font-weight:700;font-size:1rem;line-height:1.1;transition:transform .18s,box-shadow .18s,color .18s,border-color .18s}
.btn-primary{background:linear-gradient(180deg,#ff7a3d,#e8541a);color:#fff;box-shadow:0 12px 26px rgba(232,84,26,.35)}
.btn-primary:hover{transform:translateY(-2px);box-shadow:0 16px 32px rgba(232,84,26,.42)}
.btn-ghost{color:var(--ink);border-color:var(--line)}
.btn-ghost:hover{border-color:var(--accent);color:var(--accent)}
.hero .btn-ghost{color:#fff;border-color:rgba(255,255,255,.45)}
.hero .btn-ghost:hover{background:rgba(255,255,255,.12);border-color:#fff;color:#fff}

/* Bouton Google Play */
.play{display:inline-flex;align-items:center;gap:12px;padding:10px 20px 10px 12px;border-radius:16px;background:#0a1826;color:#fff;text-decoration:none;box-shadow:var(--shadow-sm);white-space:nowrap;transition:transform .18s,box-shadow .18s}
a.play:hover{transform:translateY(-2px);box-shadow:0 16px 30px rgba(8,42,70,.3)}
.play .tri{width:36px;height:36px;flex:none;display:grid;place-items:center;background:#fff;color:#0a1826;border-radius:10px}
.play .tri svg{width:16px;height:16px;display:block;margin-left:2px}
.play small{display:block;font-size:.7rem;letter-spacing:.07em;text-transform:uppercase;opacity:.7}
.play strong{display:block;font-size:1rem;line-height:1.2}
.play.is-soon{background:var(--card);color:var(--ink);border:2px dashed var(--line);box-shadow:none;cursor:default}
.play.is-soon .tri{background:linear-gradient(160deg,#ff7a3d,#e8541a);color:#fff}

/* Héros */
.hero{position:relative;overflow:hidden;color:#fff;padding:64px 0 78px;background:linear-gradient(165deg,#003457 0%,#005f8c 46%,#0193c4 100%)}
.hero::before,.hero::after{content:"";position:absolute;border-radius:50%;pointer-events:none}
.hero::before{width:560px;height:560px;right:-170px;top:-220px;background:radial-gradient(closest-side,rgba(255,255,255,.20),transparent)}
.hero::after{width:460px;height:460px;left:-150px;bottom:-240px;background:radial-gradient(closest-side,rgba(255,176,58,.32),transparent)}
.hero .inner{position:relative;display:grid;grid-template-columns:1.02fr .98fr;gap:52px;align-items:center}
.eyebrow{display:inline-flex;align-items:center;gap:8px;padding:7px 14px;border-radius:999px;background:rgba(255,255,255,.16);border:1px solid rgba(255,255,255,.25);font-size:.84rem}
.hero h1{font-size:clamp(2.15rem,4.2vw,3.4rem);line-height:1.06;margin:.55em 0 .35em;letter-spacing:-.012em}
.hero .lead{font-size:1.1rem;color:rgba(255,255,255,.92);max-width:35ch;margin:0 0 26px}
.cta-row{display:flex;flex-wrap:wrap;gap:14px;align-items:center}
.trust{display:flex;flex-wrap:wrap;gap:10px 22px;margin:26px 0 0;padding:0;list-style:none;font-size:.94rem;color:rgba(255,255,255,.86)}
.trust li{display:flex;align-items:center;gap:8px}
.trust svg{width:17px;height:17px;flex:none;color:#8ef0b0}
.hero-visual{position:relative}
.device{background:#0b1f33;padding:12px;border-radius:26px;transform:rotate(-1.4deg);box-shadow:0 30px 60px rgba(0,0,0,.4)}
.device img{display:block;width:100%;height:auto;border-radius:16px}
.hero-logo{position:absolute;left:-16px;bottom:-22px;width:104px;height:104px;object-fit:contain;transform:rotate(4deg);filter:drop-shadow(0 12px 20px rgba(0,0,0,.35))}
.bubble{position:absolute;font-weight:700;font-size:.93rem;padding:8px 15px;border-radius:999px;background:#fff;color:#0f2438;box-shadow:var(--shadow-sm)}
.bubble.b1{top:-16px;right:16px;background:var(--sun);transform:rotate(2deg)}

/* Sections */
section{padding:74px 0}
.section-head{max-width:660px;margin:0 auto 44px;text-align:center}
.kicker{display:inline-block;color:var(--accent);font-weight:700;letter-spacing:.13em;text-transform:uppercase;font-size:.76rem;margin-bottom:10px}
.section-head h2{font-size:clamp(1.65rem,3vw,2.35rem);line-height:1.14;margin:0 0 12px}
.section-head p{color:var(--muted);margin:0;font-size:1.04rem}

/* Jeux */
.games{display:grid;grid-template-columns:repeat(auto-fit,minmax(300px,1fr));gap:26px}
.game{display:flex;flex-direction:column;background:var(--card);border:1px solid var(--line);border-radius:var(--radius);overflow:hidden;box-shadow:var(--shadow-sm);transition:transform .2s,box-shadow .2s}
.game:hover{transform:translateY(-5px);box-shadow:var(--shadow)}
.game img{width:100%;height:auto;aspect-ratio:16/9;object-fit:cover;display:block;background:#0b1f33}
.game-body{padding:18px 20px 22px}
.game h3{margin:10px 0 6px;font-size:1.16rem}
.game p{margin:0;color:var(--muted);font-size:.97rem}
.tag{display:inline-block;padding:5px 11px;border-radius:999px;background:var(--c,var(--accent));color:#fff;font-size:.72rem;font-weight:700;letter-spacing:.06em;text-transform:uppercase}

/* Étapes */
.steps{display:grid;grid-template-columns:repeat(auto-fit,minmax(240px,1fr));gap:24px}
.step{background:var(--card);border:1px solid var(--line);border-radius:var(--radius);padding:26px 24px;box-shadow:var(--shadow-sm)}
.step .num{width:46px;height:46px;border-radius:14px;display:grid;place-items:center;font-weight:700;font-size:1.25rem;color:#fff;margin-bottom:16px;background:linear-gradient(160deg,#0193c4,#00457a)}
.step h3{margin:0 0 8px;font-size:1.12rem}
.step p{margin:0;color:var(--muted);font-size:.97rem}

/* Parents */
.parents{display:grid;grid-template-columns:repeat(auto-fit,minmax(280px,1fr));gap:22px}
.parent{display:flex;gap:16px;background:var(--card);border:1px solid var(--line);border-radius:22px;padding:22px;box-shadow:var(--shadow-sm)}
.parent .ico{width:44px;height:44px;flex:none;border-radius:13px;display:grid;place-items:center;background:rgba(1,147,196,.12);color:#0176a3}
@media (prefers-color-scheme:dark){.parent .ico{background:rgba(38,182,221,.16);color:#6fd6f2}}
.parent .ico svg{width:22px;height:22px}
.parent h3{margin:0 0 4px;font-size:1.04rem}
.parent p{margin:0;color:var(--muted);font-size:.94rem}
.privacy-link{text-align:center;margin:34px 0 0}

/* FAQ */
.faq{max-width:780px;margin:0 auto}
details{background:var(--card);border:1px solid var(--line);border-radius:18px;padding:16px 22px;margin-bottom:12px}
details[open]{box-shadow:var(--shadow-sm)}
summary{cursor:pointer;list-style:none;display:flex;align-items:center;justify-content:space-between;gap:18px;font-weight:700}
summary::-webkit-details-marker{display:none}
summary::after{content:"";width:9px;height:9px;flex:none;margin-right:5px;border-right:2.5px solid var(--muted);border-bottom:2.5px solid var(--muted);transform:rotate(45deg);transition:transform .2s}
details[open] summary::after{transform:rotate(-135deg)}
details p{margin:12px 0 2px;color:var(--muted);font-size:.97rem}

/* Bandeau final */
.cta-band{position:relative;overflow:hidden;border-radius:32px;padding:54px 40px;text-align:center;color:#fff;background:linear-gradient(150deg,#005f8c,#0193c4 58%,#26b6dd)}
.cta-band::before{content:"";position:absolute;width:420px;height:420px;border-radius:50%;top:-200px;right:-120px;background:radial-gradient(closest-side,rgba(255,255,255,.18),transparent)}
.cta-band h2{position:relative;margin:0 0 10px;font-size:clamp(1.6rem,3vw,2.2rem)}
.cta-band p{position:relative;margin:0 auto 26px;max-width:54ch;color:rgba(255,255,255,.92)}
.cta-band .play{position:relative}

/* Soutien */
.support{display:flex;gap:24px;align-items:center;flex-wrap:wrap;background:var(--card);border:1px solid var(--line);border-radius:var(--radius);padding:28px 32px;box-shadow:var(--shadow-sm)}
.support .heart{width:52px;height:52px;flex:none;border-radius:16px;display:grid;place-items:center;background:rgba(232,84,26,.12);color:var(--accent)}
.support .heart svg{width:26px;height:26px}
.support .texte{flex:1 1 340px}
.support h2{margin:0 0 6px;font-size:1.3rem}
.support p{margin:0;color:var(--muted);font-size:.98rem}
.support .petit{margin-top:8px;font-size:.85rem;opacity:.85}

/* Pied de page */
footer.site{margin-top:30px;padding:40px 0 56px;border-top:1px solid var(--line);color:var(--muted);font-size:.9rem}
footer.site .inner{display:flex;flex-wrap:wrap;gap:14px 26px;align-items:center;justify-content:space-between}
footer.site a{color:var(--muted);text-decoration:none}
footer.site a:hover{color:var(--accent);text-decoration:underline}

/* Page de politique */
.policy{padding:44px 0 20px}
.policy .card{background:var(--card);border:1px solid var(--line);border-radius:var(--radius);padding:clamp(20px,3vw,40px);box-shadow:var(--shadow-sm)}
.policy h1{font-size:clamp(1.7rem,3.2vw,2.3rem);line-height:1.15;margin:.1em 0 .5em}
.policy h2{font-size:1.25rem;margin:1.8em 0 .5em}
.policy h3{font-size:1.05rem;margin:1.4em 0 .4em}
.policy p,.policy li{font-size:1rem}
.policy ul{padding-left:1.15em}
.policy li{margin:.35em 0}
.policy a{color:var(--accent)}
.policy table{border-collapse:collapse;width:100%;font-size:.92rem;margin:1em 0;display:block;overflow-x:auto}
.policy th,.policy td{border:1px solid var(--line);padding:8px 10px;text-align:left;vertical-align:top}
.policy th{background:rgba(1,118,163,.12)}
.policy .back{display:inline-block;margin-bottom:18px;color:var(--muted);text-decoration:none}
.policy .back:hover{color:var(--accent)}

/* Adaptations */
/* Garde-fou : un enfant de grille garde sa largeur meme si son contenu est large
   (image, long mot), au lieu d'elargir la piste et de faire deborder la page. */
.hero .inner > *,.games > *,.steps > *,.parents > *,footer.site .inner > *{min-width:0}
.device,.hero-visual,.game img{max-width:100%}
@media (max-width:920px){
 .hero .inner{grid-template-columns:1fr;gap:40px}
 .hero-visual{max-width:540px;margin-inline:auto}
 .hero .lead{max-width:none}
}
@media (max-width:620px){
 /* Sur un telephone, le bouton reste dans le heros : l'en-tete garde le logo seul. */
 .header-cta{display:none}
 .brand{font-size:1.02rem}
 .brand img{width:36px;height:36px}
}
@media (max-width:760px){
 nav.main{display:none}
 .site-header .inner{gap:10px}
 .header-cta .play small{display:none}
 section{padding:56px 0}
 .hero{padding:44px 0 60px}
 .bubble.b1{right:6px}
}
@media (prefers-reduced-motion:reduce){
 html{scroll-behavior:auto}
 *{transition:none!important;animation:none!important}
}
"""

CHECK = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M20 6 9 17l-5-5"/></svg>'
TRI = '<svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M6 3.5v17a1 1 0 0 0 1.53.85l13-8.5a1 1 0 0 0 0-1.7l-13-8.5A1 1 0 0 0 6 3.5z"/></svg>'
SHIELD = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 3 4 6v6c0 4.5 3.4 8.3 8 9 4.6-.7 8-4.5 8-9V6l-8-3z"/></svg>'
PHONE = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="6" y="2" width="12" height="20" rx="3"/><path d="M11 18h2"/></svg>'
SPEAKER = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 9v6h4l5 4V5L8 9H4z"/><path d="M17 8a5 5 0 0 1 0 8"/></svg>'
HEART = '<svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M12 20.5S4.5 16 2.6 11.6C1.4 8.7 3.3 5.6 6.3 5.1c1.8-.3 3.6.5 4.7 2l1 1.3 1-1.3c1.1-1.5 2.9-2.3 4.7-2 3 .5 4.9 3.6 3.7 6.5C19.5 16 12 20.5 12 20.5z"/></svg>'
LOCK = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="4" y="10" width="16" height="11" rx="2.5"/><path d="M8 10V7a4 4 0 0 1 8 0v3"/></svg>'


def play_button() -> str:
    """Bouton Google Play : lien réel si PLAY_STORE_URL est rempli, sinon invitation « Bientôt »."""
    if PLAY_STORE_URL:
        return (
            '<a class="play" href="' + html.escape(PLAY_STORE_URL) + '" target="_blank" rel="noopener">'
            '<span class="tri">' + TRI + '</span>'
            '<span><small>Disponible sur</small><strong>Google Play</strong></span></a>'
        )
    return (
        '<span class="play is-soon" title="La fiche Google Play ouvrira ici dès la publication">'
        '<span class="tri">' + TRI + '</span>'
        '<span><small>Bientôt sur</small><strong>Google Play</strong></span></span>'
    )


def announce_bar() -> str:
    if PLAY_STORE_URL:
        return (
            '<div class="announce">' + NAME + ' est disponible : '
            '<a href="' + html.escape(PLAY_STORE_URL) + '">télécharger sur Google Play</a> !</div>'
        )
    return (
        '<div class="announce">L\'application arrive bientôt sur Google Play : '
        'cette page sera mise à jour le jour de la sortie.</div>'
    )


def header(root: str = "") -> str:
    return f"""<header class="site-header">
  <div class="wrap inner">
    <a class="brand" href="{root}index.html"><img src="{root}logo.png" alt="" width="42" height="42">{NAME}</a>
    <nav class="main" aria-label="Sommaire">
      <a href="{root}index.html#jeux">Les jeux</a>
      <a href="{root}index.html#parents">Pour les parents</a>
      <a href="{root}index.html#questions">Questions</a>
      <a href="{root}confidentialite.html">Confidentialité</a>
    </nav>
    <div class="header-cta">{play_button()}</div>
  </div>
</header>"""


def footer(root: str = "") -> str:
    return f"""<footer class="site">
  <div class="wrap inner">
    <div class="brand"><img src="{root}logo.png" alt="" width="32" height="32">{NAME} · {EDITOR}</div>
    <div>
      <a href="{root}confidentialite.html">Politique de confidentialité</a> ·
      <a href="mailto:{EMAIL}">{EMAIL}</a>
    </div>
  </div>
</footer>"""


def page(title: str, body: str, description: str, canonical: str) -> str:
    return f"""<!doctype html>
<html lang="fr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>{html.escape(title)}</title>
<meta name="description" content="{html.escape(description)}">
<meta name="theme-color" content="#005f8c">
<link rel="canonical" href="{canonical}">
<link rel="icon" href="favicon.png" sizes="64x64">
<link rel="apple-touch-icon" href="apple-touch-icon.png">
<meta property="og:type" content="website">
<meta property="og:site_name" content="{NAME}">
<meta property="og:title" content="{html.escape(title)}">
<meta property="og:description" content="{html.escape(description)}">
<meta property="og:image" content="{SITE_URL}captures/rythme.jpg">
<meta property="og:url" content="{canonical}">
<meta name="twitter:card" content="summary_large_image">
<style>{CSS}</style>
</head>
<body>
{announce_bar()}
{header()}
{body}
{footer()}
</body>
</html>
"""

def save_jpeg(src: Path, dst: Path, width: int, quality: int = 82) -> None:
    """Capture optimisée pour le web ; copie brute si Pillow n'est pas installé."""
    try:
        from PIL import Image
    except ImportError:
        shutil.copyfile(src, dst.with_suffix(src.suffix))
        return
    with Image.open(src) as im:
        im = im.convert("RGB")
        if im.width > width:
            im = im.resize((width, round(im.height * width / im.width)), Image.Resampling.LANCZOS)
        im.save(dst, "JPEG", quality=quality, optimize=True, progressive=True)


def save_logo(src: Path, dst: Path, size: int, background=None) -> None:
    """Logo réduit : PNG transparent, ou posé sur un fond uni pour l'icône iOS."""
    try:
        from PIL import Image
    except ImportError:
        shutil.copyfile(src, dst)
        return
    with Image.open(src) as im:
        im = im.convert("RGBA")
        im.thumbnail((size, size), Image.Resampling.LANCZOS)
        if background is None:
            im.save(dst, "PNG", optimize=True)
        else:
            canvas = Image.new("RGBA", (size, size), background)
            canvas.paste(im, ((size - im.width) // 2, (size - im.height) // 2), im)
            canvas.convert("RGB").save(dst, "PNG", optimize=True)


def support_block() -> str:
    """Bloc « Soutenir le projet » : n'apparaît que lorsque DONATION_URL est renseignée."""
    if not DONATION_URL:
        return ""
    return f"""<section id="soutenir" style="padding-top:0">
  <div class="wrap">
    <div class="support">
      <span class="heart">{HEART}</span>
      <div class="texte">
        <h2>L'application reste gratuite</h2>
        <p>Pas de compte, pas de publicité personnalisée : les illustrations, les voix et les mises à jour
        sont financées par les familles qui veulent bien y contribuer.</p>
        <p class="petit">Le montant est libre — 1 € par mois suffit déjà — et vous pouvez arrêter quand vous voulez.</p>
      </div>
      <a class="btn btn-primary" href="{html.escape(DONATION_URL)}" target="_blank" rel="noopener">Soutenir le projet</a>
    </div>
  </div>
</section>

"""


def build_home() -> str:
    cards = []
    for game in GAMES:
        cards.append(
            '    <article class="game" style="--c:' + game["color"] + '">\n'
            '      <img src="captures/' + game["capture"] + '.jpg" alt="Capture du jeu '
            + html.escape(game["title"]) + '" loading="lazy" width="1120" height="630">\n'
            '      <div class="game-body">\n'
            '        <span class="tag">' + html.escape(game["tag"]) + '</span>\n'
            '        <h3>' + html.escape(game["title"]) + '</h3>\n'
            '        <p>' + html.escape(game["text"]) + '</p>\n'
            '      </div>\n'
            '    </article>'
        )

    steps = []
    for index, (title, text) in enumerate(STEPS, start=1):
        steps.append(
            '    <div class="step">\n'
            '      <div class="num">' + str(index) + '</div>\n'
            '      <h3>' + html.escape(title) + '</h3>\n'
            '      <p>' + html.escape(text) + '</p>\n'
            '    </div>'
        )

    icons = [SHIELD, PHONE, SPEAKER, LOCK]
    parents = []
    for index, (title, text) in enumerate(PARENTS):
        parents.append(
            '    <div class="parent">\n'
            '      <div class="ico">' + icons[index % len(icons)] + '</div>\n'
            '      <div><h3>' + html.escape(title) + '</h3><p>' + html.escape(text) + '</p></div>\n'
            '    </div>'
        )

    faq = []
    for title, text in FAQ:
        faq.append(
            '    <details>\n'
            '      <summary>' + html.escape(title) + '</summary>\n'
            '      <p>' + html.escape(text) + '</p>\n'
            '    </details>'
        )

    sep = chr(10)
    cta_mail = (
        '<p style="margin-top:22px;margin-bottom:0"><a href="mailto:' + EMAIL
        + '" style="color:#fff;font-weight:700">' + EMAIL + '</a></p>'
    )
    return """<main>
<section class="hero">
  <div class="wrap inner">
    <div>
      <span class="eyebrow">Application Android · 5 à 8 ans</span>
      <h1>Apprendre à lire<br>en s'amusant</h1>
      <p class="lead">Six petits jeux pour écouter les sons, repérer les lettres et construire des mots. Une voix accompagne chaque consigne : pas besoin de savoir lire pour jouer.</p>
      <div class="cta-row">
        """ + play_button() + """
        <a class="btn btn-ghost" href="#jeux">Découvrir les jeux</a>
      </div>
      <ul class="trust">
        <li>""" + CHECK + """Sans compte</li>
        <li>""" + CHECK + """Aucun achat pour jouer</li>
        <li>""" + CHECK + """Fonctionne hors ligne</li>
      </ul>
    </div>
    <div class="hero-visual">
      <div class="device">
        <img src="captures/rythme.jpg" alt="Le jeu de la course au rythme : le personnage et son buggy sur une route de campagne" width="1120" height="630">
      </div>
      <img class="hero-logo" src="logo.png" alt="" width="104" height="104">
      <span class="bubble b1">5-8 ans</span>
    </div>
  </div>
</section>

<section id="jeux">
  <div class="wrap">
    <div class="section-head">
      <span class="kicker">Six mini-jeux</span>
      <h2>Une grande aventure, six façons de lire</h2>
      <p>Chaque jeu s'attaque à un morceau de la lecture : les lettres, les sons, les syllabes, les mots. Les niveaux s'adaptent aux réussites de l'enfant.</p>
    </div>
    <div class="games">
""" + sep.join(cards) + """
    </div>
  </div>
</section>

<section id="comment">
  <div class="wrap">
    <div class="section-head">
      <span class="kicker">Comment ça marche</span>
      <h2>Trois étapes, et c'est parti</h2>
    </div>
    <div class="steps">
""" + sep.join(steps) + """
    </div>
  </div>
</section>

<section id="parents">
  <div class="wrap">
    <div class="section-head">
      <span class="kicker">Pour les parents et les enseignants</span>
      <h2>Un jeu pour la maison ou la classe</h2>
      <p>Jusqu'à 12 joueurs sur la même tablette, chacun avec son personnage et sa progression. Aucune donnée ne quitte l'appareil.</p>
    </div>
    <div class="parents">
""" + sep.join(parents) + """
    </div>
    <p class="privacy-link"><a href="confidentialite.html">Lire la politique de confidentialité</a></p>
  </div>
</section>

<section id="questions">
  <div class="wrap">
    <div class="section-head">
      <span class="kicker">Questions fréquentes</span>
      <h2>Ce que les parents demandent</h2>
    </div>
    <div class="faq">
""" + sep.join(faq) + """
    </div>
  </div>
</section>

""" + support_block() + """<section id="telecharger" style="padding-top:0">
  <div class="wrap">
    <div class="cta-band">
      <h2>Bientôt dans le Google Play Store</h2>
      <p>""" + NAME + """ est en préparation pour Android. En attendant, écrivez-nous : nous préviendrons les premiers parents et enseignants dès que l'application sera disponible.</p>
      """ + play_button() + """
      """ + cta_mail + """
    </div>
  </div>
</section>
</main>"""


def build_privacy() -> str:
    md = (STORE / "privacy-policy-fr.md").read_text(encoding="utf-8")
    if "[À COMPLÉTER" in md:
        sys.exit("Il reste des [À COMPLÉTER] dans privacy-policy-fr.md : corrige-les avant de publier.")
    md = re.sub(r"<!--.*?-->", "", md, flags=re.S)  # notes de l'éditeur
    body = markdown.markdown(md, extensions=["tables", "sane_lists"])
    body = body.replace("<h1>", '<h1 id="top">', 1)
    return (
        '<main class="policy"><div class="wrap">'
        '<a class="back" href="index.html">&#8592; Retour à l\'accueil</a>'
        '<div class="card">' + body + '</div>'
        '</div></main>'
    )


OUT.mkdir(parents=True, exist_ok=True)
(OUT / "index.html").write_text(
    page(NAME + " — jeux de lecture pour les 5-8 ans", build_home(), META_DESC, SITE_URL + "index.html"),
    encoding="utf-8",
)
(OUT / "confidentialite.html").write_text(
    page(
        "Politique de confidentialité — " + NAME,
        build_privacy(),
        "Politique de confidentialité de l'application " + NAME + ".",
        SITE_URL + "confidentialite.html",
    ),
    encoding="utf-8",
)
(OUT / ".nojekyll").write_text("", encoding="utf-8")

# Images : captures optimisées, logo et icônes.
(OUT / "captures").mkdir(exist_ok=True)
for game in GAMES:
    save_jpeg(
        ANDROID / "assets/images/captures" / (game["capture"] + ".png"),
        OUT / "captures" / (game["capture"] + ".jpg"),
        width=1120,
    )
save_logo(ANDROID / "assets/images/logo_appli-removebg.png", OUT / "logo.png", size=512)
save_logo(ANDROID / "assets/images/logo_appli-removebg.png", OUT / "favicon.png", size=64)
save_logo(
    ANDROID / "assets/images/logo_appli-removebg.png",
    OUT / "apple-touch-icon.png",
    size=180,
    background=(1, 118, 163, 255),
)

# Police de l'application (SIL Open Font License) et sa licence.
(OUT / "fonts").mkdir(exist_ok=True)
for font in ("Fredoka-Medium.ttf", "Fredoka-Bold.ttf"):
    shutil.copyfile(ANDROID / "assets/fonts/static" / font, OUT / "fonts" / font)
shutil.copyfile(ANDROID / "assets/fonts/OFL.txt", OUT / "fonts" / "OFL.txt")

# Fichiers de vérification de propriété demandés par Google (Play Console, Search Console).
for verification in Path(__file__).parent.glob("google*.html"):
    shutil.copyfile(verification, OUT / verification.name)

print("Site écrit dans", OUT)
