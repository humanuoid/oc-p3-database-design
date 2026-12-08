#!/usr/bin/env python3

from __future__ import annotations

import os
import re
from io import BytesIO
from pathlib import Path
from zipfile import ZipFile

import pandas as pd
import requests


ROOT_DIR = Path(__file__).resolve().parents[1]
DATA_DIR = ROOT_DIR / "Resources" / "Data"
ARCHIVE_URL = os.getenv(
    "DATA_ARCHIVE_URL",
    "https://s3.eu-west-1.amazonaws.com/course.oc-static.com/projects/"
    "922_Data+Engineer/922_P3/Donne%CC%81es-immo+(2).zip",
)

SOURCES = {
    "donnees_communes.xlsx": "data_cities.csv",
    "fr-esr-referentiel-geographique.xlsx": "data_ref_geo.csv",
    "Valeurs-foncières.xlsx": "data_transactions.csv",
}


def find_member(archive: ZipFile, filename: str) -> str:
    for member in archive.namelist():
        if Path(member).name == filename:
            return member
    raise FileNotFoundError(f"Fichier absent de l’archive : {filename}")


def format_numeric_decimals(value: str) -> str:
    if re.fullmatch(r"-?\d+\.\d+", value):
        return value.replace(".", ",")
    return value


def format_transactions_dates(dataframe: pd.DataFrame) -> None:
    column = "Date mutation"
    if column not in dataframe:
        return

    column_values = dataframe[column].astype("string")
    serial_dates = pd.to_datetime(
        pd.to_numeric(column_values, errors="coerce"),
        unit="D",
        origin="1899-12-30",
        errors="coerce",
    )
    text_dates = pd.to_datetime(column_values, errors="coerce")
    dates = serial_dates.where(serial_dates.notna(), text_dates)
    formatted_dates = dates.dt.strftime("%Y/%m/%d")
    dataframe[column] = formatted_dates.fillna(column_values)


def convert_workbook(archive: ZipFile, source_name: str, output_name: str) -> None:
    member = find_member(archive, source_name)
    workbook = BytesIO(archive.read(member))
    dataframe = pd.read_excel(
        workbook,
        dtype=str,
        keep_default_na=False,
        engine="openpyxl",
    )

    if output_name == "data_transactions.csv":
        format_transactions_dates(dataframe)
        dataframe = dataframe.apply(
            lambda column: column.map(format_numeric_decimals)
        )

    output_path = DATA_DIR / output_name
    dataframe.to_csv(
        output_path,
        sep=";",
        index=False,
        encoding="utf-8",
        lineterminator="\n",
    )
    print(f"{output_path}: {len(dataframe)} lignes de données")


def main() -> None:
    DATA_DIR.mkdir(parents=True, exist_ok=True)

    response = requests.get(ARCHIVE_URL, timeout=60)
    response.raise_for_status()

    with ZipFile(BytesIO(response.content)) as archive:
        for source_name, output_name in SOURCES.items():
            convert_workbook(archive, source_name, output_name)


if __name__ == "__main__":
    main()
