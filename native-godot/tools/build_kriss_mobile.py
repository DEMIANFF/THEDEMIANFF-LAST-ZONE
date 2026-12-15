#!/usr/bin/env python3
"""Build a texture-bounded mobile derivative of the recovered Aurora V2 KRISS.

The source GLB is byte-pinned. Geometry, topology, UVs, node hierarchy,
transforms and source material assignments are preserved. Only embedded
texture resolution and demonstrably redundant opaque alpha blending change.
"""
from __future__ import annotations
import argparse
import hashlib
import io
import json
from pathlib import Path
import struct
from PIL import Image

SOURCE_SHA256 = "e8e5d75243a36936250b400593484bc4bbd550ae4925218fc83d6cb0e6aa2287"
AUTHOR = "Ngakau Blake (https://sketchfab.com/Punch-Kat)"
LICENSE = "CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/)"
SOURCE = "https://sketchfab.com/3d-models/kriss-vector-smg-1454b627e1bc4b50a87b2665ac41244e"
MAX_TEXTURE = 512


def _parse_glb(original: bytes) -> tuple[dict, bytes]:
    if len(original) < 20 or original[:4] != b"glTF":
        raise ValueError("Expected a GLB 2.0 container")
    magic, version, total = struct.unpack_from("<4sII", original, 0)
    if magic != b"glTF" or version != 2 or total != len(original):
        raise ValueError("Invalid GLB header or byte length")
    offset = 12
    document = None
    binary = None
    while offset < len(original):
        if offset + 8 > len(original):
            raise ValueError("Truncated GLB chunk header")
        size, kind = struct.unpack_from("<II", original, offset)
        offset += 8
        if offset + size > len(original):
            raise ValueError("Truncated GLB chunk")
        chunk = original[offset:offset + size]
        offset += size
        if kind == 0x4E4F534A:
            if document is not None:
                raise ValueError("Duplicate GLB JSON chunk")
            document = json.loads(chunk)
        elif kind == 0x004E4942:
            if binary is not None:
                raise ValueError("Duplicate GLB binary chunk")
            binary = chunk
    if document is None or binary is None:
        raise ValueError("GLB must contain one JSON and one BIN chunk")
    if len(document.get("buffers", [])) != 1:
        raise ValueError("Expected one embedded glTF buffer")
    if document["buffers"][0].get("byteLength", 0) > len(binary):
        raise ValueError("Embedded buffer is shorter than declared")
    return document, binary


def _triangles(document: dict) -> int:
    total = 0
    for mesh in document.get("meshes", []):
        for primitive in mesh.get("primitives", []):
            if "indices" in primitive:
                total += document["accessors"][primitive["indices"]]["count"] // 3
            else:
                total += document["accessors"][primitive["attributes"]["POSITION"]]["count"] // 3
    return total


def build(source: Path, destination: Path) -> dict:
    original = source.read_bytes()
    if hashlib.sha256(original).hexdigest() != SOURCE_SHA256:
        raise ValueError("KRISS source differs from the recovered Aurora V2 original")
    document, binary = _parse_glb(original)
    extras = document.get("asset", {}).get("extras", {})
    if extras.get("author") != AUTHOR or extras.get("license") != LICENSE or extras.get("source") != SOURCE:
        raise ValueError("KRISS author, source or license metadata does not match the supplied original")
    if document.get("skins") or document.get("animations"):
        raise ValueError("Unexpected rig or animation; this mobile model is expected to be static")
    if len(document.get("meshes", [])) != 51 or _triangles(document) != 4359:
        raise ValueError("KRISS geometry differs from the inspected V2 source")
    images = document.get("images", [])
    if len(images) != 4:
        raise ValueError("Expected the four embedded original texture images")
    views = document["bufferViews"]
    replacements: dict[int, bytes] = {}
    opaque_images: set[int] = set()
    source_pixels = mobile_pixels = 0
    for index, image in enumerate(images):
        view_index = image.get("bufferView")
        if not isinstance(view_index, int) or view_index in replacements:
            raise ValueError("Unexpected or shared texture buffer view")
        view = views[view_index]
        start = int(view.get("byteOffset", 0))
        length = int(view["byteLength"])
        if start < 0 or length <= 0 or start + length > len(binary):
            raise ValueError("Texture buffer view outside embedded buffer")
        texture = Image.open(io.BytesIO(binary[start:start + length]))
        texture.load()
        has_alpha = "A" in texture.getbands() or "transparency" in texture.info
        texture = texture.convert("RGBA" if has_alpha else "RGB")
        source_pixels += texture.width * texture.height
        if not has_alpha or texture.getchannel("A").getextrema() == (255, 255):
            opaque_images.add(index)
        texture.thumbnail((MAX_TEXTURE, MAX_TEXTURE), Image.Resampling.LANCZOS)
        mobile_pixels += texture.width * texture.height
        output = io.BytesIO()
        texture.save(output, format="PNG", optimize=True)
        replacements[view_index] = output.getvalue()
        image["mimeType"] = "image/png"

    opaque_conversions = 0
    for material in document.get("materials", []):
        pbr = material.get("pbrMetallicRoughness", {})
        texture_ref = pbr.get("baseColorTexture", {}).get("index")
        source_index = document.get("textures", [])[texture_ref].get("source") if texture_ref is not None else None
        if (material.get("alphaMode") == "BLEND" and source_index in opaque_images
                and pbr.get("baseColorFactor", [1, 1, 1, 1])[3] == 1):
            material["alphaMode"] = "OPAQUE"
            opaque_conversions += 1

    output_binary = bytearray()
    for index, view in enumerate(views):
        start = int(view.get("byteOffset", 0))
        length = int(view["byteLength"])
        if start < 0 or length < 0 or start + length > len(binary):
            raise ValueError("Buffer view outside embedded buffer")
        chunk = replacements.get(index, binary[start:start + length])
        output_binary.extend(b"\x00" * (-len(output_binary) % 4))
        view["byteOffset"] = len(output_binary)
        view["byteLength"] = len(chunk)
        output_binary.extend(chunk)
    output_binary.extend(b"\x00" * (-len(output_binary) % 4))
    document["buffers"][0]["byteLength"] = len(output_binary)
    asset_extras = document["asset"].setdefault("extras", {})
    asset_extras["source_sha256"] = SOURCE_SHA256
    asset_extras["changes"] = (
        "Embedded textures resized to at most 512x512; opaque alpha blending removed only "
        "where alpha is fully opaque. Original 51 meshes, 4,359 triangles, UV/accessor "
        "geometry, node hierarchy, transforms and material assignments retained. "
        "Source contains no rig or animation clips."
    )
    encoded = json.dumps(document, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
    encoded += b" " * (-len(encoded) % 4)
    output = struct.pack("<4sII", b"glTF", 2, 28 + len(encoded) + len(output_binary))
    output += struct.pack("<II", len(encoded), 0x4E4F534A) + encoded
    output += struct.pack("<II", len(output_binary), 0x004E4942) + output_binary
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_bytes(output)
    return {
        "source_sha256": SOURCE_SHA256,
        "source_bytes": len(original),
        "mobile_sha256": hashlib.sha256(output).hexdigest(),
        "mobile_bytes": len(output),
        "source_texture_pixels": source_pixels,
        "mobile_texture_pixels": mobile_pixels,
        "textures": len(images),
        "triangles": _triangles(document),
        "meshes": len(document.get("meshes", [])),
        "rigs": len(document.get("skins", [])),
        "animations": len(document.get("animations", [])),
        "opaque_material_conversions": opaque_conversions,
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()
    print(json.dumps(build(args.source, args.destination), indent=2))
