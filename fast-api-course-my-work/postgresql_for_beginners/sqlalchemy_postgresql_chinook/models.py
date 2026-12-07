from __future__ import annotations

from datetime import datetime
from decimal import Decimal

from sqlalchemy import (
    DateTime,
    ForeignKey,
    Identity,
    Index,
    Integer,
    Numeric,
    PrimaryKeyConstraint,
    String,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from .db.base import Base


class Artist(Base):
    __tablename__ = "artists"

    artist_id: Mapped[int] = mapped_column(
        Integer, Identity(always=False), primary_key=True
    )
    name: Mapped[str | None] = mapped_column(String(120))

    albums: Mapped[list[Album]] = relationship(back_populates="artist")


class Album(Base):
    __tablename__ = "albums"
    __table_args__ = (Index("ix_albums_artist_id", "artist_id"),)

    album_id: Mapped[int] = mapped_column(
        Integer, Identity(always=False), primary_key=True
    )
    title: Mapped[str] = mapped_column(String(160))
    artist_id: Mapped[int] = mapped_column(
        ForeignKey(
            "artists.artist_id",
            ondelete="NO ACTION",
            onupdate="NO ACTION",
        )
    )

    artist: Mapped[Artist] = relationship(back_populates="albums")
    tracks: Mapped[list[Track]] = relationship(back_populates="album")


class Employee(Base):
    __tablename__ = "employees"
    __table_args__ = (Index("ix_employees_reports_to", "reports_to"),)

    employee_id: Mapped[int] = mapped_column(
        Integer, Identity(always=False), primary_key=True
    )
    last_name: Mapped[str] = mapped_column(String(20))
    first_name: Mapped[str] = mapped_column(String(20))
    title: Mapped[str | None] = mapped_column(String(30))
    reports_to: Mapped[int | None] = mapped_column(
        ForeignKey(
            "employees.employee_id",
            ondelete="NO ACTION",
            onupdate="NO ACTION",
        )
    )
    birth_date: Mapped[datetime | None] = mapped_column(DateTime(timezone=False))
    hire_date: Mapped[datetime | None] = mapped_column(DateTime(timezone=False))
    address: Mapped[str | None] = mapped_column(String(70))
    city: Mapped[str | None] = mapped_column(String(40))
    state: Mapped[str | None] = mapped_column(String(40))
    country: Mapped[str | None] = mapped_column(String(40))
    postal_code: Mapped[str | None] = mapped_column(String(10))
    phone: Mapped[str | None] = mapped_column(String(24))
    fax: Mapped[str | None] = mapped_column(String(24))
    email: Mapped[str | None] = mapped_column(String(60))

    manager: Mapped[Employee | None] = relationship(
        back_populates="reports",
        remote_side=[employee_id],
    )
    reports: Mapped[list[Employee]] = relationship(back_populates="manager")
    customers: Mapped[list[Customer]] = relationship(back_populates="support_rep")


class Customer(Base):
    __tablename__ = "customers"
    __table_args__ = (Index("ix_customers_support_rep_id", "support_rep_id"),)

    customer_id: Mapped[int] = mapped_column(
        Integer, Identity(always=False), primary_key=True
    )
    first_name: Mapped[str] = mapped_column(String(40))
    last_name: Mapped[str] = mapped_column(String(20))
    company: Mapped[str | None] = mapped_column(String(80))
    address: Mapped[str | None] = mapped_column(String(70))
    city: Mapped[str | None] = mapped_column(String(40))
    state: Mapped[str | None] = mapped_column(String(40))
    country: Mapped[str | None] = mapped_column(String(40))
    postal_code: Mapped[str | None] = mapped_column(String(10))
    phone: Mapped[str | None] = mapped_column(String(24))
    fax: Mapped[str | None] = mapped_column(String(24))
    email: Mapped[str] = mapped_column(String(60))
    support_rep_id: Mapped[int | None] = mapped_column(
        ForeignKey(
            "employees.employee_id",
            ondelete="NO ACTION",
            onupdate="NO ACTION",
        )
    )

    support_rep: Mapped[Employee | None] = relationship(back_populates="customers")
    invoices: Mapped[list[Invoice]] = relationship(back_populates="customer")


class Invoice(Base):
    __tablename__ = "invoices"
    __table_args__ = (Index("ix_invoices_customer_id", "customer_id"),)

    invoice_id: Mapped[int] = mapped_column(
        Integer, Identity(always=False), primary_key=True
    )
    customer_id: Mapped[int] = mapped_column(
        ForeignKey(
            "customers.customer_id",
            ondelete="NO ACTION",
            onupdate="NO ACTION",
        )
    )
    invoice_date: Mapped[datetime] = mapped_column(DateTime(timezone=False))
    billing_address: Mapped[str | None] = mapped_column(String(70))
    billing_city: Mapped[str | None] = mapped_column(String(40))
    billing_state: Mapped[str | None] = mapped_column(String(40))
    billing_country: Mapped[str | None] = mapped_column(String(40))
    billing_postal_code: Mapped[str | None] = mapped_column(String(10))
    total: Mapped[Decimal] = mapped_column(Numeric(10, 2))

    customer: Mapped[Customer] = relationship(back_populates="invoices")
    items: Mapped[list[InvoiceItem]] = relationship(back_populates="invoice")


class InvoiceItem(Base):
    __tablename__ = "invoice_items"
    __table_args__ = (
        Index("ix_invoice_items_invoice_id", "invoice_id"),
        Index("ix_invoice_items_track_id", "track_id"),
    )

    invoice_line_id: Mapped[int] = mapped_column(
        Integer, Identity(always=False), primary_key=True
    )
    invoice_id: Mapped[int] = mapped_column(
        ForeignKey(
            "invoices.invoice_id",
            ondelete="NO ACTION",
            onupdate="NO ACTION",
        )
    )
    track_id: Mapped[int] = mapped_column(
        ForeignKey(
            "tracks.track_id",
            ondelete="NO ACTION",
            onupdate="NO ACTION",
        )
    )
    unit_price: Mapped[Decimal] = mapped_column(Numeric(10, 2))
    quantity: Mapped[int] = mapped_column(Integer)

    invoice: Mapped[Invoice] = relationship(back_populates="items")
    track: Mapped[Track] = relationship(back_populates="invoice_items")


class Genre(Base):
    __tablename__ = "genres"

    genre_id: Mapped[int] = mapped_column(
        Integer, Identity(always=False), primary_key=True
    )
    name: Mapped[str | None] = mapped_column(String(120))

    tracks: Mapped[list[Track]] = relationship(back_populates="genre")


class MediaType(Base):
    __tablename__ = "media_types"

    media_type_id: Mapped[int] = mapped_column(
        Integer, Identity(always=False), primary_key=True
    )
    name: Mapped[str | None] = mapped_column(String(120))

    tracks: Mapped[list[Track]] = relationship(back_populates="media_type")


class Track(Base):
    __tablename__ = "tracks"
    __table_args__ = (
        Index("ix_tracks_album_id", "album_id"),
        Index("ix_tracks_genre_id", "genre_id"),
        Index("ix_tracks_media_type_id", "media_type_id"),
    )

    track_id: Mapped[int] = mapped_column(
        Integer, Identity(always=False), primary_key=True
    )
    name: Mapped[str] = mapped_column(String(200))
    album_id: Mapped[int | None] = mapped_column(
        ForeignKey(
            "albums.album_id",
            ondelete="NO ACTION",
            onupdate="NO ACTION",
        )
    )
    media_type_id: Mapped[int] = mapped_column(
        ForeignKey(
            "media_types.media_type_id",
            ondelete="NO ACTION",
            onupdate="NO ACTION",
        )
    )
    genre_id: Mapped[int | None] = mapped_column(
        ForeignKey(
            "genres.genre_id",
            ondelete="NO ACTION",
            onupdate="NO ACTION",
        )
    )
    composer: Mapped[str | None] = mapped_column(String(220))
    milliseconds: Mapped[int] = mapped_column(Integer)
    bytes: Mapped[int | None] = mapped_column(Integer)
    unit_price: Mapped[Decimal] = mapped_column(Numeric(10, 2))

    album: Mapped[Album | None] = relationship(back_populates="tracks")
    media_type: Mapped[MediaType] = relationship(back_populates="tracks")
    genre: Mapped[Genre | None] = relationship(back_populates="tracks")
    invoice_items: Mapped[list[InvoiceItem]] = relationship(back_populates="track")
    playlist_entries: Mapped[list[PlaylistTrack]] = relationship(back_populates="track")


class Playlist(Base):
    __tablename__ = "playlists"

    playlist_id: Mapped[int] = mapped_column(
        Integer, Identity(always=False), primary_key=True
    )
    name: Mapped[str | None] = mapped_column(String(120))

    track_entries: Mapped[list[PlaylistTrack]] = relationship(
        back_populates="playlist"
    )


class PlaylistTrack(Base):
    __tablename__ = "playlist_track"
    __table_args__ = (
        PrimaryKeyConstraint(
            "playlist_id",
            "track_id",
            name="playlist_track_pkey",
        ),
        Index("ix_playlist_track_track_id", "track_id"),
    )

    playlist_id: Mapped[int] = mapped_column(
        ForeignKey(
            "playlists.playlist_id",
            ondelete="NO ACTION",
            onupdate="NO ACTION",
        ),
        primary_key=True,
    )
    track_id: Mapped[int] = mapped_column(
        ForeignKey(
            "tracks.track_id",
            ondelete="NO ACTION",
            onupdate="NO ACTION",
        ),
        primary_key=True,
    )

    playlist: Mapped[Playlist] = relationship(back_populates="track_entries")
    track: Mapped[Track] = relationship(back_populates="playlist_entries")
