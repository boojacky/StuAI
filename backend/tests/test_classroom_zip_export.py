"""classroom ZIP export/import unit checks"""
import zipfile
from io import BytesIO
from uuid import uuid4

import pytest

from app.dependencies.auth import get_current_user_id
from app.main import app
from app.models.classroom_session import ClassroomSession
from app.models.user import User
from app.services.classroom_zip_export import (
    CLASSROOM_ZIP_FORMAT,
    build_classroom_zip_bytes,
    parse_classroom_zip_bytes,
)


def _sample_scenes():
    return [
        {
            "id": "s1",
            "type": "slide",
            "title": "分布函数",
            "bullets": ["定义 $F(x)=P\\{X\\leqslant x\\}$"],
            "speaker_notes": "强调定义域",
        },
        {
            "id": "s2",
            "type": "quiz",
            "title": "检测",
            "questions": [
                {
                    "id": "q1",
                    "type": "single",
                    "question": "取值范围？",
                    "options": [{"label": "A", "text": "$[0,1]$"}],
                    "answer": ["A"],
                }
            ],
        },
    ]


def test_build_and_parse_classroom_zip_roundtrip():
    data, filename = build_classroom_zip_bytes(
        title="第二章 随机变量",
        subject="概率论",
        source_type="course_concept",
        source_scope_key="course:abc:node:1",
        outline={"scenes": [{"id": "s1", "type": "slide"}]},
        scenes=_sample_scenes(),
        seed={
            "title": "第二章",
            "key_points": ["分布函数", "密度"],
            "textbook_excerpt": "x" * 9000,
            "concept_map": {"nodes": [{"title": "F(x)"}, {"title": "p(x)"}]},
        },
        session_id="11111111-1111-1111-1111-111111111111",
    )
    assert filename.endswith(".stuai-classroom.zip")
    assert data[:2] == b"PK"

    with zipfile.ZipFile(BytesIO(data)) as zf:
        names = set(zf.namelist())
    assert {"manifest.json", "outline.json", "scenes.json", "seed.json", "README.txt"} <= names

    parsed = parse_classroom_zip_bytes(data)
    assert parsed["manifest"]["format"] == CLASSROOM_ZIP_FORMAT
    assert parsed["manifest"]["sceneCount"] == 2
    assert len(parsed["scenes"]) == 2
    assert parsed["scenes"][0]["id"] == "s1"
    assert "concept_map_summary" in parsed["seed"]
    assert len(parsed["seed"]["textbook_excerpt"]) < 9000


def test_parse_rejects_wrong_format():
    buf = BytesIO()
    with zipfile.ZipFile(buf, "w") as zf:
        zf.writestr(
            "manifest.json",
            '{"format":"other","formatVersion":1}',
        )
        zf.writestr(
            "scenes.json",
            '[{"id":"s1","type":"slide"}]',
        )
    with pytest.raises(ValueError, match="不支持的课堂包格式"):
        parse_classroom_zip_bytes(buf.getvalue())


def test_build_requires_scenes():
    with pytest.raises(ValueError, match="尚无场景"):
        build_classroom_zip_bytes(
            title="空",
            subject=None,
            source_type="concept_task",
            source_scope_key="x",
            outline={},
            scenes=[],
        )


@pytest.mark.asyncio
async def test_student_cannot_export_or_import_zip(client, test_session):
    student_id = uuid4()
    app.dependency_overrides[get_current_user_id] = lambda: student_id
    try:
        test_session.add(
            User(
                id=student_id,
                email=f"student-{student_id.hex[:8]}@example.com",
                role="student",
                hashed_password="x",
            )
        )
        session = ClassroomSession(
            id=uuid4(),
            user_id=student_id,
            source_type="concept_task",
            source_scope_key=f"concept:{uuid4()}",
            title="学生课堂",
            subject="数学",
            status="ready",
            scenes_json=_sample_scenes(),
            outline_json={},
            seed_json={},
        )
        test_session.add(session)
        await test_session.commit()

        export_resp = await client.get(
            f"/api/interactive-classroom/sessions/{session.id}/export-zip"
        )
        assert export_resp.status_code == 403

        data, _ = build_classroom_zip_bytes(
            title="学生课堂",
            subject="数学",
            source_type="concept_task",
            source_scope_key=session.source_scope_key,
            outline={},
            scenes=_sample_scenes(),
        )
        import_resp = await client.post(
            f"/api/interactive-classroom/sessions/{session.id}/import-zip",
            files={"file": ("classroom.stuai-classroom.zip", data, "application/zip")},
        )
        assert import_resp.status_code == 403
    finally:
        app.dependency_overrides.pop(get_current_user_id, None)
