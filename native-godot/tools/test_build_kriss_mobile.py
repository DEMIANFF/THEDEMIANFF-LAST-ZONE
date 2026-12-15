from __future__ import annotations
import hashlib
import importlib.util
import io
import json
from pathlib import Path
import struct
import tempfile
import unittest
from PIL import Image

SCRIPT = Path(__file__).with_name("build_kriss_mobile.py")
spec = importlib.util.spec_from_file_location("build_kriss_mobile", SCRIPT)
module = importlib.util.module_from_spec(spec)
assert spec.loader is not None
spec.loader.exec_module(module)


def _png(size=(768, 768)) -> bytes:
    image = Image.new("RGB", size, (90, 120, 150))
    output = io.BytesIO()
    image.save(output, format="PNG")
    return output.getvalue()


def _make_fixture(path: Path) -> bytes:
    binary = bytearray()
    views = []
    images = []
    for _ in range(4):
        binary.extend(b"\x00" * (-len(binary) % 4))
        payload = _png()
        offset = len(binary)
        binary.extend(payload)
        views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(payload)})
        images.append({"bufferView": len(views) - 1, "mimeType": "image/png"})

    accessors = []
    meshes = []
    nodes = []
    for index in range(51):
        index_count = 3 if index < 50 else (4359 - 50) * 3
        accessors.append({"count": index_count, "componentType": 5123, "type": "SCALAR"})
        meshes.append({"name": f"FixtureMesh{index}", "primitives": [{"indices": index}]})
        nodes.append({"name": f"FixtureNode{index}", "mesh": index})

    document = {
        "asset": {"version": "2.0", "generator": "unit-test", "extras": {
            "author": module.AUTHOR, "license": module.LICENSE, "source": module.SOURCE}},
        "scene": 0,
        "scenes": [{"nodes": list(range(51))}],
        "nodes": nodes,
        "meshes": meshes,
        "accessors": accessors,
        "bufferViews": views,
        "buffers": [{"byteLength": len(binary)}],
        "images": images,
        "textures": [{"source": index} for index in range(4)],
        "materials": [{"alphaMode": "BLEND", "pbrMetallicRoughness": {
            "baseColorTexture": {"index": 0}, "baseColorFactor": [1, 1, 1, 1]}}],
    }
    encoded = json.dumps(document, separators=(",", ":")).encode()
    encoded += b" " * (-len(encoded) % 4)
    payload = bytes(binary)
    glb = struct.pack("<4sII", b"glTF", 2, 28 + len(encoded) + len(payload))
    glb += struct.pack("<II", len(encoded), 0x4E4F534A) + encoded
    glb += struct.pack("<II", len(payload), 0x004E4942) + payload
    path.write_bytes(glb)
    return glb


class BuildKrissMobileTests(unittest.TestCase):
    def test_rejects_changed_source_bytes(self):
        with tempfile.TemporaryDirectory() as temporary:
            source = Path(temporary) / "wrong.glb"
            destination = Path(temporary) / "out.glb"
            source.write_bytes(b"not-the-approved-source")
            with self.assertRaisesRegex(ValueError, "differs from the recovered"):
                module.build(source, destination)

    def test_resizes_textures_and_preserves_geometry_contract(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            source = root / "source.glb"
            destination = root / "mobile.glb"
            original = _make_fixture(source)
            module.SOURCE_SHA256 = hashlib.sha256(original).hexdigest()
            original_document, _ = module._parse_glb(original)

            report = module.build(source, destination)
            output_document, output_binary = module._parse_glb(destination.read_bytes())

            self.assertEqual(report["meshes"], 51)
            self.assertEqual(report["triangles"], 4359)
            self.assertEqual(report["rigs"], 0)
            self.assertEqual(report["animations"], 0)
            self.assertEqual(report["textures"], 4)
            self.assertEqual(report["opaque_material_conversions"], 1)
            self.assertEqual(output_document["materials"][0]["alphaMode"], "OPAQUE")
            self.assertEqual(output_document["nodes"], original_document["nodes"])
            self.assertEqual(output_document["meshes"], original_document["meshes"])
            self.assertEqual(output_document["accessors"], original_document["accessors"])
            self.assertEqual(module._triangles(output_document), 4359)

            for image in output_document["images"]:
                view = output_document["bufferViews"][image["bufferView"]]
                start = view.get("byteOffset", 0)
                pixels = output_binary[start:start + view["byteLength"]]
                texture = Image.open(io.BytesIO(pixels))
                self.assertLessEqual(max(texture.size), 512)
            self.assertLess(destination.stat().st_size, source.stat().st_size)


if __name__ == "__main__":
    unittest.main(verbosity=2)
