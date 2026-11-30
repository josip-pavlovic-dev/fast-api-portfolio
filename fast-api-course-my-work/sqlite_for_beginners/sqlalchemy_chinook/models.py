from __future__ import annotations

from datetime import datetime
from decimal import Decimal

from sqlalchemy import DateTime, ForeignKey, Index, Integer, Numeric, NVARCHAR, PrimaryKeyConstraint
from sqlalchemy.orm import Mapped, mapped_column, relationship

from .db.base import Base


class Artist(Base):
    __tablename__ = "artists"
    __table_args__ = {"sqlite_autoincrement": True}

    artist_id: Mapped[int] = mapped_column("ArtistId", Integer, primary_key=True)
    name: Mapped[str | None] = mapped_column("Name", NVARCHAR(120))

    albums: Mapped[list[Album]] = relationship(back_populates="artist")


class Album(Base):
    __tablename__ = "albums"
    __table_args__ = (
        Index("IFK_AlbumArtistId", "ArtistId"),
        {"sqlite_autoincrement": True},
    )

    album_id: Mapped[int] = mapped_column("AlbumId", Integer, primary_key=True)
    title: Mapped[str] = mapped_column("Title", NVARCHAR(160))
    artist_id: Mapped[int] = mapped_column(
        "ArtistId", ForeignKey("artists.ArtistId", ondelete="NO ACTION", onupdate="NO ACTION")
    )

    artist: Mapped[Artist] = relationship(back_populates="albums")
    tracks: Mapped[list[Track]] = relationship(back_populates="album")


class Employee(Base):
    __tablename__ = "employees"
    __table_args__ = (
        Index("IFK_EmployeeReportsTo", "ReportsTo"),
        {"sqlite_autoincrement": True},
    )

    employee_id: Mapped[int] = mapped_column("EmployeeId", Integer, primary_key=True)
    last_name: Mapped[str] = mapped_column("LastName", NVARCHAR(20))
    first_name: Mapped[str] = mapped_column("FirstName", NVARCHAR(20))
    title: Mapped[str | None] = mapped_column("Title", NVARCHAR(30))
    reports_to: Mapped[int | None] = mapped_column(
        "ReportsTo",
        ForeignKey("employees.EmployeeId", ondelete="NO ACTION", onupdate="NO ACTION"),
    )
    birth_date: Mapped[datetime | None] = mapped_column("BirthDate", DateTime)
    hire_date: Mapped[datetime | None] = mapped_column("HireDate", DateTime)
    address: Mapped[str | None] = mapped_column("Address", NVARCHAR(70))
    city: Mapped[str | None] = mapped_column("City", NVARCHAR(40))
    state: Mapped[str | None] = mapped_column("State", NVARCHAR(40))
    country: Mapped[str | None] = mapped_column("Country", NVARCHAR(40))
    postal_code: Mapped[str | None] = mapped_column("PostalCode", NVARCHAR(10))
    phone: Mapped[str | None] = mapped_column("Phone", NVARCHAR(24))
    fax: Mapped[str | None] = mapped_column("Fax", NVARCHAR(24))
    email: Mapped[str | None] = mapped_column("Email", NVARCHAR(60))

    manager: Mapped[Employee | None] = relationship(
        back_populates="reports", remote_side=[employee_id]
    )
    reports: Mapped[list[Employee]] = relationship(back_populates="manager")
    customers: Mapped[list[Customer]] = relationship(back_populates="support_rep")


class Customer(Base):
    __tablename__ = "customers"
    __table_args__ = (
        Index("IFK_CustomerSupportRepId", "SupportRepId"),
        {"sqlite_autoincrement": True},
    )

    customer_id: Mapped[int] = mapped_column("CustomerId", Integer, primary_key=True)
    first_name: Mapped[str] = mapped_column("FirstName", NVARCHAR(40))
    last_name: Mapped[str] = mapped_column("LastName", NVARCHAR(20))
    company: Mapped[str | None] = mapped_column("Company", NVARCHAR(80))
    address: Mapped[str | None] = mapped_column("Address", NVARCHAR(70))
    city: Mapped[str | None] = mapped_column("City", NVARCHAR(40))
    state: Mapped[str | None] = mapped_column("State", NVARCHAR(40))
    country: Mapped[str | None] = mapped_column("Country", NVARCHAR(40))
    postal_code: Mapped[str | None] = mapped_column("PostalCode", NVARCHAR(10))
    phone: Mapped[str | None] = mapped_column("Phone", NVARCHAR(24))
    fax: Mapped[str | None] = mapped_column("Fax", NVARCHAR(24))
    email: Mapped[str] = mapped_column("Email", NVARCHAR(60))
    support_rep_id: Mapped[int | None] = mapped_column(
        "SupportRepId",
        ForeignKey("employees.EmployeeId", ondelete="NO ACTION", onupdate="NO ACTION"),
    )

    support_rep: Mapped[Employee | None] = relationship(back_populates="customers")
    invoices: Mapped[list[Invoice]] = relationship(back_populates="customer")


class Invoice(Base):
    __tablename__ = "invoices"
    __table_args__ = (
        Index("IFK_InvoiceCustomerId", "CustomerId"),
        {"sqlite_autoincrement": True},
    )

    invoice_id: Mapped[int] = mapped_column("InvoiceId", Integer, primary_key=True)
    customer_id: Mapped[int] = mapped_column(
        "CustomerId",
        ForeignKey("customers.CustomerId", ondelete="NO ACTION", onupdate="NO ACTION"),
    )
    invoice_date: Mapped[datetime] = mapped_column("InvoiceDate", DateTime)
    billing_address: Mapped[str | None] = mapped_column("BillingAddress", NVARCHAR(70))
    billing_city: Mapped[str | None] = mapped_column("BillingCity", NVARCHAR(40))
    billing_state: Mapped[str | None] = mapped_column("BillingState", NVARCHAR(40))
    billing_country: Mapped[str | None] = mapped_column("BillingCountry", NVARCHAR(40))
    billing_postal_code: Mapped[str | None] = mapped_column("BillingPostalCode", NVARCHAR(10))
    total: Mapped[Decimal] = mapped_column("Total", Numeric(10, 2))

    customer: Mapped[Customer] = relationship(back_populates="invoices")
    items: Mapped[list[InvoiceItem]] = relationship(back_populates="invoice")


class InvoiceItem(Base):
    __tablename__ = "invoice_items"
    __table_args__ = (
        Index("IFK_InvoiceLineInvoiceId", "InvoiceId"),
        Index("IFK_InvoiceLineTrackId", "TrackId"),
        {"sqlite_autoincrement": True},
    )

    invoice_line_id: Mapped[int] = mapped_column("InvoiceLineId", Integer, primary_key=True)
    invoice_id: Mapped[int] = mapped_column(
        "InvoiceId",
        ForeignKey("invoices.InvoiceId", ondelete="NO ACTION", onupdate="NO ACTION"),
    )
    track_id: Mapped[int] = mapped_column(
        "TrackId", ForeignKey("tracks.TrackId", ondelete="NO ACTION", onupdate="NO ACTION")
    )
    unit_price: Mapped[Decimal] = mapped_column("UnitPrice", Numeric(10, 2))
    quantity: Mapped[int] = mapped_column("Quantity", Integer)

    invoice: Mapped[Invoice] = relationship(back_populates="items")
    track: Mapped[Track] = relationship(back_populates="invoice_items")


class Genre(Base):
    __tablename__ = "genres"
    __table_args__ = {"sqlite_autoincrement": True}

    genre_id: Mapped[int] = mapped_column("GenreId", Integer, primary_key=True)
    name: Mapped[str | None] = mapped_column("Name", NVARCHAR(120))

    tracks: Mapped[list[Track]] = relationship(back_populates="genre")


class MediaType(Base):
    __tablename__ = "media_types"
    __table_args__ = {"sqlite_autoincrement": True}

    media_type_id: Mapped[int] = mapped_column("MediaTypeId", Integer, primary_key=True)
    name: Mapped[str | None] = mapped_column("Name", NVARCHAR(120))

    tracks: Mapped[list[Track]] = relationship(back_populates="media_type")


class Track(Base):
    __tablename__ = "tracks"
    __table_args__ = (
        Index("IFK_TrackAlbumId", "AlbumId"),
        Index("IFK_TrackGenreId", "GenreId"),
        Index("IFK_TrackMediaTypeId", "MediaTypeId"),
        {"sqlite_autoincrement": True},
    )

    track_id: Mapped[int] = mapped_column("TrackId", Integer, primary_key=True)
    name: Mapped[str] = mapped_column("Name", NVARCHAR(200))
    album_id: Mapped[int | None] = mapped_column(
        "AlbumId", ForeignKey("albums.AlbumId", ondelete="NO ACTION", onupdate="NO ACTION")
    )
    media_type_id: Mapped[int] = mapped_column(
        "MediaTypeId",
        ForeignKey("media_types.MediaTypeId", ondelete="NO ACTION", onupdate="NO ACTION"),
    )
    genre_id: Mapped[int | None] = mapped_column(
        "GenreId", ForeignKey("genres.GenreId", ondelete="NO ACTION", onupdate="NO ACTION")
    )
    composer: Mapped[str | None] = mapped_column("Composer", NVARCHAR(220))
    milliseconds: Mapped[int] = mapped_column("Milliseconds", Integer)
    bytes: Mapped[int | None] = mapped_column("Bytes", Integer)
    unit_price: Mapped[Decimal] = mapped_column("UnitPrice", Numeric(10, 2))

    album: Mapped[Album | None] = relationship(back_populates="tracks")
    media_type: Mapped[MediaType] = relationship(back_populates="tracks")
    genre: Mapped[Genre | None] = relationship(back_populates="tracks")
    invoice_items: Mapped[list[InvoiceItem]] = relationship(back_populates="track")
    playlist_entries: Mapped[list[PlaylistTrack]] = relationship(back_populates="track")


class Playlist(Base):
    __tablename__ = "playlists"
    __table_args__ = {"sqlite_autoincrement": True}

    playlist_id: Mapped[int] = mapped_column("PlaylistId", Integer, primary_key=True)
    name: Mapped[str | None] = mapped_column("Name", NVARCHAR(120))

    track_entries: Mapped[list[PlaylistTrack]] = relationship(back_populates="playlist")


class PlaylistTrack(Base):
    __tablename__ = "playlist_track"
    __table_args__ = (
        PrimaryKeyConstraint("PlaylistId", "TrackId", name="PK_PlaylistTrack"),
        Index("IFK_PlaylistTrackTrackId", "TrackId"),
    )

    playlist_id: Mapped[int] = mapped_column(
        "PlaylistId",
        ForeignKey("playlists.PlaylistId", ondelete="NO ACTION", onupdate="NO ACTION"),
        primary_key=True,
    )
    track_id: Mapped[int] = mapped_column(
        "TrackId",
        ForeignKey("tracks.TrackId", ondelete="NO ACTION", onupdate="NO ACTION"),
        primary_key=True,
    )

    playlist: Mapped[Playlist] = relationship(back_populates="track_entries")
    track: Mapped[Track] = relationship(back_populates="playlist_entries")
