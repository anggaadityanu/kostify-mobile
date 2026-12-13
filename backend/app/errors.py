from fastapi import HTTPException


def validation_error(errors: dict[str, list[str]]) -> HTTPException:
    return HTTPException(
        status_code=422,
        detail={"message": "Validasi gagal.", "errors": errors},
    )