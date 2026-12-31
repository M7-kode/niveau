class_name Reglages extends RefCounted
## Tout ce qui se règle est ici. Longueurs en mètres, durées en secondes.

const COURANT := {"lente": 0.35, "normale": 0.50, "rapide": 0.60}  # vitesse du bateau (m/s)
# Ce que chaque courant change en plus de sa vitesse. C'est ici que se règle la difficulté.
#   renfort : vitesse du courant à la sortie, par rapport à l'entrée
#   papier : temps avant papier détrempé (s)
#   livre : part de papier mouillée par un livre touché (la moitié pour un coup de canard)
#   canard : vitesse de l'eau à partir de laquelle il s'énerve (m/s)
const DIFFICULTE := {
	"lente": {"renfort": 1.10, "papier": 60.0, "livre": 0.08, "canard": 0.62},
	"normale": {"renfort": 1.25, "papier": 36.0, "livre": 0.15, "canard": 0.55},
	"rapide": {"renfort": 1.20, "papier": 28.0, "livre": 0.20, "canard": 0.52},
}
const EAU_VITESSE := 0.90        # vitesse maximale de l'eau (m/s)
const EAU_ACCELERATION := 2.4    # montée en vitesse, puis freinage (m/s²)
const EAU_MIN := 0.12
const EAU_MAX := 3.90

const COQUE_DEMI := 0.52         # demi-longueur de la coque
const COQUE_HAUT := 0.30         # haut de la coque au-dessus de l'eau
const TIRANT := 0.10             # partie sous l'eau
const MAT_DEMI := 0.22           # demi-largeur du mât
const MAT_HAUT := 0.67           # haut du mât au-dessus de l'eau
const TOLERANCE := 0.03          # indulgence des collisions


# Contact
const PAUSE_CHOC := 0.08         # arrêt bref quand le papier touche
const ECLAT := 0.3               # éclat blanc sur le bateau
const CONFETTIS := 8
const NAUFRAGE := 0.55           # le bateau descend jusqu'au sol
const ECHEC_APRES := 0.45        # le message arrive ; pause et naufrage tiennent sous une seconde
const ECHECS_AVANT_AIDE := 3     # « Ralentir le courant » est proposé après ces échecs

# Livres trempés : ils suivent l'eau qui descend, mais remontent lentement
const LIVRE_REMONTE := 0.10      # vitesse de remontée (m/s)
const LIVRE_DEMI := 0.24         # demi-longueur
const LIVRE_EPAIS := 0.035       # demi-épaisseur
const FREIN := 0.5               # part de vitesse gardée après un livre touché
const FREIN_DUREE := 1.0

# Canard : il nage devant ; si l'eau bouge vite, il revient et repousse le bateau
const CANARD_AVANCE := 1.7       # distance devant le bateau (m)
const CANARD_DEMI := 0.32
const CANARD_CHARGE := 1.5       # vitesse quand il s'énerve (m/s)
const CANARD_NAGE := 0.8         # vitesse de retour à sa place, en plus du courant
const CANARD_REPOS := 1.2        # il boude après un coup
const RECUL := 0.45              # durée du recul du bateau
const RECUL_VITESSE := 0.8

# Caisses : chacune flotte à partir de sa cote, puis s'écarte vers le fond
const CAISSE_DERIVE := 0.32      # vitesse vers le fond (m/s)
const CAISSE_DEMI := 0.30        # demi-largeur
const CAISSE_PROFONDEUR := 0.25  # demi-profondeur
const CAISSE_FOND := -2.30       # elle s'arrête là
const COQUE_PROFONDEUR := 0.19   # demi-profondeur du bateau

# Menus et transitions
const MENU_EAU := 0.12
const REPRISE := 0.4
const FIN_DE_PIECE := 1.2
const RECOMMENCER_TENU := 0.5    # durée d'appui sur R
const MOLETTE := 0.12            # durée d'appui simulée par un cran de molette
const EAU_VUE_ECHEC := 2.0       # hauteur d'eau maximale affichée sous le message d'échec

# Son
const EAU_ETOUFFE := 2.0         # au-dessus, la musique passe dans le filtre
const FILTRE_OUVERT := 18000.0   # coupure du filtre (Hz)
const FILTRE_FERME := 500.0
const SON_FOND_JEU := 1.0        # volumes de 0 à 1 et plus : l'eau reste devant la musique
const SON_FOND_MENU := 0.7
const SON_REMOUS := 1.3
const SON_BULLES := 0.8
const GOUTTE_MIN := 1.5          # temps entre deux gouttes
const GOUTTE_MAX := 5.0

# Fluidité : en dessous de ce nombre d'images par seconde pendant ce temps, l'image s'allège
const FLUIDITE_MIN := 54.0
const FLUIDITE_ATTENTE := 2.5
