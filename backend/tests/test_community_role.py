from app.routers.community import _community_role_title


def test_community_role_title():
    assert _community_role_title("teacher") == "教师"
    assert _community_role_title("student") == "学生"
    assert _community_role_title("admin") == "管理员"
    assert _community_role_title(None) == "学习者"
    assert _community_role_title("unknown") == "学习者"
