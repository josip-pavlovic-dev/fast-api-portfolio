from sqlalchemy import Integer, Text, create_engine, select
from sqlalchemy.orm import DeclarativeBase, Mapped, Session, mapped_column


def main() -> None:
    class Base(DeclarativeBase):
        pass

    class Note(Base):
        __tablename__ = "notes"

        note_id: Mapped[int] = mapped_column(Integer, primary_key=True)
        note_text: Mapped[str] = mapped_column(Text, nullable=False)

    engine = create_engine("sqlite+pysqlite:///:memory:")
    Base.metadata.create_all(engine)

    with Session(engine) as session:
        session.add(Note(note_text="Moja prva baza"))
        session.commit()
        note = session.scalars(select(Note)).one()
        print(note.note_id, note.note_text)

    engine.dispose()


if __name__ == "__main__":
    main()
