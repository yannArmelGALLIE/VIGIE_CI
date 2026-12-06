import csv
import json
import random
from datetime import datetime, timedelta, timezone

random.seed(20261206)

# Date de référence alignée sur la démo (6 décembre 2026)
TODAY = datetime(2026, 12, 6, 8, 0, 0, tzinfo=timezone.utc)
DAYS_SPAN = 45  # J-44 à J-0 inclus (45 jours)

LOCALITES = [
    "Yamoussoukro",
    "Cocody",
    "Yopougon",
    "Abobo",
    "Adjamé",
    "Bouaké",
    "Korhogo",
    "Botro",
]

SYNDROMES = [
    "Diarrhée aiguë",
    "Fièvre et toux",
    "Éruption cutanée",
    "Syndrome fébrile aigu",
]

TRANCHES_AGE = ["0-4", "5-14", "15-24", "25-44", "45-64", "65+"]
SEXES = ["Homme", "Femme"]
SOURCES = ["ASC", "Citoyen"]
VIGILANCES = ["Normale", "Modérée", "Élevée"]


def make_record(idx: int, day_offset: int, locality: str, syndrome: str, forced_recent: bool = False):
    """
    day_offset: 0 = aujourd'hui (J-0), 1 = hier (J-1), ..., 44 = J-44.
    """
    received_dt = (TODAY - timedelta(days=day_offset)).replace(
        hour=random.randint(6, 20),
        minute=random.randint(0, 59),
        second=random.randint(0, 59),
    )

    if forced_recent:
        onset_offset = random.randint(0, 2)
    else:
        onset_offset = random.randint(0, 3)

    onset_date = (received_dt - timedelta(days=onset_offset)).date().isoformat()
    source = "ASC" if forced_recent else random.choices(SOURCES, weights=[0.7, 0.3], k=1)[0]
    vigilance = "Élevée" if forced_recent else random.choices(VIGILANCES, weights=[0.5, 0.3, 0.2], k=1)[0]

    return {
        "id": f"SIG-{idx:04d}",
        "localite": locality,
        "syndrome": syndrome,
        "date_debut": onset_date,
        "recu_le": received_dt.strftime("%Y-%m-%dT%H:%M:%SZ"),
        "tranche_age": random.choice(TRANCHES_AGE),
        "sexe": random.choice(SEXES),
        "taille_foyer": random.randint(1, 6),
        "vigilance": vigilance,
        "source": source,
    }


def generate_dataset(total_target: int = 320):
    records = []
    idx = 1

    # 1. Foyer injecté dans les 7 derniers jours (J-6 à J-0) sur Botro / Diarrhée aiguë
    # Volume très bas sur J-35..J-8 (moyenne ~1) et 14 cas sur J-6..J-0 -> dépasse largement max(5, 2 * moy)
    for _ in range(14):
        offset = random.randint(0, 6)
        records.append(make_record(idx, offset, "Botro", "Diarrhée aiguë", forced_recent=True))
        idx += 1

    # 2. Signalements de fond sur les 45 jours (J-44 à J-0) across all 8 localities
    while len(records) < total_target:
        # Répartition équilibrée sur les 8 localités (avec légère pondération sur les grandes communes)
        locality = random.choices(
            LOCALITES,
            weights=[1.1, 1.3, 1.4, 1.3, 1.1, 1.1, 1.0, 0.8],
            k=1,
        )[0]

        # Éviter de gonfler artificiellement Botro / Diarrhée aiguë hors pic
        if locality == "Botro":
            syndrome = random.choice(["Fièvre et toux", "Éruption cutanée", "Syndrome fébrile aigu"])
            day_offset = random.randint(7, DAYS_SPAN - 1)
        else:
            syndrome = random.choice(SYNDROMES)
            day_offset = random.randint(0, DAYS_SPAN - 1)

        records.append(make_record(idx, day_offset, locality, syndrome, forced_recent=False))
        idx += 1

    # Tri chronologique décroissant (plus récents en premier)
    records.sort(key=lambda r: r["recu_le"], reverse=True)
    return records


if __name__ == "__main__":
    data = generate_dataset(320)

    with open("vigie_demo_signalements.json", "w", encoding="utf-8") as f_json:
        json.dump(data, f_json, ensure_ascii=False, indent=2)

    with open("vigie_demo_signalements.csv", "w", newline="", encoding="utf-8") as f_csv:
        writer = csv.DictWriter(f_csv, fieldnames=list(data[0].keys()))
        writer.writeheader()
        writer.writerows(data)

    print(f"Généré {len(data)} signalements dans vigie_demo_signalements.json et .csv")