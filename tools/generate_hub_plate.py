from pathlib import Path
import qrcode
from qrcode.image.svg import SvgPathImage

HUB_URL = "https://mysseralmuqrinfactory.sa/qr"
HUB_LABEL = "المركز الرقمي الموحّد"
BASE_DIR = Path(__file__).resolve().parent


def generate_hub_plate(
    template_file: str = str(BASE_DIR / "amq_plate_ready_for_qr.svg"),
    out_file: str = str(BASE_DIR / "amq_plate_hub_final.svg"),
) -> None:
    qr = qrcode.QRCode(
        version=None,
        error_correction=qrcode.constants.ERROR_CORRECT_H,
        box_size=10,
        border=0,
    )
    qr.add_data(HUB_URL)
    qr.make(fit=True)
    qr_svg = qr.make_image(image_factory=SvgPathImage).to_string(encoding="unicode")

    plate = Path(template_file).read_text(encoding="utf-8")
    plate = plate.replace("الرقم التسلسلي (Serial No.)", "الباركود الموحّد للمصنع")
    plate = plate.replace(
        '<text id="SERIAL_TEXT" x="109" y="40.2" text-anchor="end" font-family="Consolas, monospace" font-size="3.45" font-weight="bold" fill="#FFFFFF">AMQ-26-MJ-1042-01-9A</text>',
        f'<text id="SERIAL_TEXT" x="109" y="40.2" text-anchor="end" font-family="Tahoma, Arial, sans-serif" font-size="3.35" font-weight="bold" fill="#FFFFFF">{HUB_LABEL}</text>',
    )

    start = plate.index('<g id="QR_INSERT_ZONE" transform="translate(13, 19)">')
    end = plate.index("</g>", start) + 4
    qr_paths = qr_svg[qr_svg.index("<path"):qr_svg.rindex("</svg>")]
    merged_qr = (
        f'<g id="QR_INSERT_ZONE" transform="translate(13, 19)">'
        f'<svg width="36" height="36" viewBox="0 0 {qr.modules_count * 10} {qr.modules_count * 10}">'
        f"{qr_paths}</svg></g>"
    )
    plate = plate[:start] + merged_qr + plate[end:]
    Path(out_file).write_text(plate, encoding="utf-8")
    print(f"Saved hub plate SVG: {out_file}")


if __name__ == "__main__":
    generate_hub_plate()
