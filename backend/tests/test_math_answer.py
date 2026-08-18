from app.services.math_answer import math_answer_matches, normalize_math_expression


def test_fraction_decimal_and_latex_fraction_match() -> None:
    assert math_answer_matches("0.5", r"\frac{1}{2}")
    assert math_answer_matches(r"\frac{2}{4}", "1/2")
    assert math_answer_matches("2/4", "0.5")


def test_math_answer_list_matches_ordered_blanks() -> None:
    assert math_answer_matches(["0.5", r"\sqrt{4}"], [r"\frac{1}{2}", "2"])


def test_multipart_string_matches_times_or_semicolon() -> None:
    assert math_answer_matches("0.65; 3.9", "0.65×3.9")
    assert math_answer_matches("0.65 × 3.9", ["0.65", "3.9"])
    assert math_answer_matches("0.65,3.9", "0.65*3.9")


def test_math_answer_does_not_treat_choice_labels_as_math() -> None:
    assert not math_answer_matches("A", "B")


def test_latex_expression_normalization() -> None:
    assert normalize_math_expression(r"$\left\frac{2}{4}\right$") == "((2)/(4))"
