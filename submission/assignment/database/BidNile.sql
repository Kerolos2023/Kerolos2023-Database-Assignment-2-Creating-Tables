CREATE DATABASE BideNiLe

GO
CREATE SCHEMA [Identity];

GO
CREATE SCHEMA Operations;

GO
CREATE SCHEMA Catalogue;

GO
CREATE SCHEMA Marketplace;


GO

CREATE TABLE [Identity].City
(
Id INT IDENTITY NOT NULL 
	CONSTRAINT PK_CITY PRIMARY KEY,

CityName NVARCHAR(60) NOT NULL,

CountryCode CHAR(2) NOT NULL,

CONSTRAINT  UQ_CityName_CountryCode
	UNIQUE (CityName, CountryCode),

CONSTRAINT CK_CountryCode
        CHECK (CountryCode IN ('EG', 'SA', 'AE'))
);
GO



CREATE TABLE [Identity].Member
(
    MemberId UNIQUEIDENTIFIER NOT NULL
        CONSTRAINT DF_MemberId DEFAULT NEWSEQUENTIALID(),

    FullName NVARCHAR(120) NOT NULL,
    Email VARCHAR(254) NOT NULL,
    Mobile VARCHAR(20) NOT NULL,
    NationalIdOrPassport VARCHAR(30) NOT NULL,

    BirthDate DATE NOT NULL,
    IsVerified BIT NOT NULL
        CONSTRAINT DF_IsVerified DEFAULT 0,

    RegisteredAt DATETIMEOFFSET NOT NULL
        CONSTRAINT DF_Member_RegisteredAt DEFAULT SYSDATETIMEOFFSET(),

    CityId INT NOT NULL,
    InvitedByMemberId UNIQUEIDENTIFIER NULL,

    CONSTRAINT PK_Member
        PRIMARY KEY (MemberId),

    CONSTRAINT UQ_Member_Email
        UNIQUE (Email),

    CONSTRAINT UQ_Member_NationalIdOrPassport
        UNIQUE (NationalIdOrPassport),

    CONSTRAINT CK_Member_Adult
        CHECK (BirthDate <= DATEADD(YEAR, -18, CONVERT(DATE, GETDATE())))
);
GO



CREATE TABLE [Identity].Wallet
(
    MemberId UNIQUEIDENTIFIER NOT NULL,

    Balance DECIMAL(18,2) NOT NULL
        CONSTRAINT DF_Wallet_Balance DEFAULT 0,

    AmountOnHold DECIMAL(18,2) NOT NULL
        CONSTRAINT DF_Wallet_AmountOnHold DEFAULT 0,

    CurrencyCode CHAR(3) NOT NULL
        CONSTRAINT DF_Wallet_CurrencyCode DEFAULT 'EGP',

    LastUpdatedAt DATETIME2(3) NOT NULL
        CONSTRAINT DF_Wallet_LastUpdatedAt DEFAULT SYSUTCDATETIME(),

    CONSTRAINT PK_Wallet
        PRIMARY KEY (MemberId),

    CONSTRAINT CK_Wallet_Balance
        CHECK (Balance >= 0),

    CONSTRAINT CK_Wallet_AmountOnHold
        CHECK (AmountOnHold >= 0 AND AmountOnHold <= Balance)
);
GO




CREATE TABLE Operations.Warehouse
(
    WarehouseId INT IDENTITY(1,1) NOT NULL,
    WarehouseName NVARCHAR(100) NOT NULL,
    Capacity INT NOT NULL,
    Latitude FLOAT NOT NULL,
    Longitude FLOAT NOT NULL,

    CityId INT NOT NULL,
    ManagerId UNIQUEIDENTIFIER NOT NULL,
    StartManagerDate DATE NOT NULL,

    CONSTRAINT PK_Warehouse
        PRIMARY KEY (WarehouseId),

    CONSTRAINT UQ_Warehouse_WarehouseName
        UNIQUE (WarehouseName),

    CONSTRAINT UQ_Warehouse_ManagerId
        UNIQUE (ManagerId),

    CONSTRAINT CK_Warehouse_Capacity
        CHECK (Capacity > 0),

    CONSTRAINT CK_Warehouse_Latitude
        CHECK (Latitude BETWEEN -90 AND 90),

    CONSTRAINT CK_Warehouse_Longitude
        CHECK (Longitude BETWEEN -180 AND 180)
);
GO



CREATE TABLE Operations.Employee
(
    MemberId UNIQUEIDENTIFIER NOT NULL,
    WarehouseId INT NOT NULL,

    CONSTRAINT PK_Employee
        PRIMARY KEY (MemberId)
);
GO



CREATE TABLE Catalogue.Category
(
    CategoryCode INT NOT NULL,
    NameEn NVARCHAR(100) NOT NULL,
    NameAr NVARCHAR(50) NULL,
    CommissionRate DECIMAL(5,2) NOT NULL,

    CONSTRAINT PK_Category
        PRIMARY KEY (CategoryCode),

    CONSTRAINT UQ_Category_NameEn
        UNIQUE (NameEn),

    CONSTRAINT CK_Category_CommissionRate
        CHECK (CommissionRate BETWEEN 0 AND 30)
);
GO



CREATE TABLE Catalogue.Item
(
    ItemId INT IDENTITY(1,1) NOT NULL,
    Title NVARCHAR(200) NOT NULL,
    Description NVARCHAR(MAX) NULL,
    ConditionScore TINYINT NOT NULL
    CONSTRAINT CK_Item_ConditionScore
    CHECK (ConditionScore BETWEEN 1 AND 5),
    Specifications NVARCHAR(MAX) NULL,
    ListedAt DATETIME2(3) NOT NULL
        CONSTRAINT DF_Item_ListedAt DEFAULT SYSUTCDATETIME(),

    SellerId UNIQUEIDENTIFIER NOT NULL,
    CategoryCode INT NOT NULL,
    InspectorId UNIQUEIDENTIFIER NULL,
    WarehouseId INT NULL,

    CONSTRAINT PK_Item
        PRIMARY KEY (ItemId),

        CONSTRAINT CK_Item_Specifications_JSON
        CHECK (Specifications IS NULL OR ISJSON(Specifications) = 1)
);
GO


CREATE TABLE Catalogue.ItemPhoto
(
    ItemId INT NOT NULL,
    Position TINYINT NOT NULL,
    URL VARCHAR(500) NOT NULL,
    IsMain BIT NOT NULL
        CONSTRAINT DF_ItemPhoto_IsMain DEFAULT 0,

    CONSTRAINT PK_ItemPhoto
        PRIMARY KEY (ItemId, Position),

    CONSTRAINT CK_ItemPhoto_Position
        CHECK (Position BETWEEN 1 AND 20)
);
GO



CREATE TABLE Marketplace.Auction
(
    AuctionId INT IDENTITY(1,1) NOT NULL,
    ItemId INT NOT NULL,

    StartingPrice DECIMAL(18,2) NOT NULL,
    ReservePrice DECIMAL(18,2) NULL,
    BidIncrement DECIMAL(18,2) NOT NULL,

    StartAt DATETIME2(3) NOT NULL,
    EndAt DATETIME2(3) NOT NULL,

    Status VARCHAR(20) NOT NULL
        CONSTRAINT DF_Auction_Status DEFAULT 'Scheduled',

    CONSTRAINT PK_Auction
        PRIMARY KEY (AuctionId),

    CONSTRAINT CK_Auction_StartingPrice
        CHECK (StartingPrice > 0),

    CONSTRAINT CK_Auction_ReservePrice
        CHECK (ReservePrice IS NULL OR ReservePrice >= StartingPrice),

    CONSTRAINT CK_Auction_BidIncrement
        CHECK (BidIncrement > 0),

    CONSTRAINT CK_Auction_EndAt
        CHECK (EndAt > StartAt),

    CONSTRAINT CK_Auction_Status
        CHECK (Status IN ('Scheduled', 'Active', 'Completed', 'Cancelled'))
);
GO




CREATE TABLE Marketplace.Bid
(
    BidId BIGINT IDENTITY(1,1) NOT NULL,
    AuctionId INT NOT NULL,
    MemberId UNIQUEIDENTIFIER NOT NULL,

    Amount DECIMAL(18,2) NOT NULL,
    PlacedAt DATETIME2(3) NOT NULL
        CONSTRAINT DF_Bid_PlacedAt DEFAULT SYSUTCDATETIME(),

    IpAddress VARCHAR(45) NOT NULL,

    CONSTRAINT PK_Bid
        PRIMARY KEY (BidId),

    CONSTRAINT UQ_Bid_AuctionId_Amount
        UNIQUE (AuctionId, Amount),

    CONSTRAINT CK_Bid_Amount
        CHECK (Amount > 0)
);
GO



CREATE TABLE Marketplace.Follow
(
    AuctionId INT NOT NULL,
    MemberId UNIQUEIDENTIFIER NOT NULL,

    FollowedAt DATETIME2(3) NOT NULL
        CONSTRAINT DF_Follow_FollowedAt DEFAULT SYSUTCDATETIME(),

    CONSTRAINT PK_Follow
        PRIMARY KEY (AuctionId, MemberId)
);
GO
ALTER TABLE [Identity].[Member]
    ADD CONSTRAINT FK_CityId
    FOREIGN KEY ([CityId])
    REFERENCES [Identity].[City] (Id);

ALTER TABLE [Identity].Member
    ADD CONSTRAINT FK_Member_InvitedByMember
    FOREIGN KEY (InvitedByMemberId)
    REFERENCES [Identity].Member (MemberId);
GO

ALTER TABLE [Identity].Wallet
    ADD CONSTRAINT FK_Wallet_Member
    FOREIGN KEY (MemberId)
    REFERENCES [Identity].Member (MemberId);
GO

ALTER TABLE Operations.Warehouse
    ADD CONSTRAINT FK_Warehouse_City
    FOREIGN KEY (CityId)
    REFERENCES [Identity].City (Id);
GO

ALTER TABLE Operations.Employee
    ADD CONSTRAINT FK_Employee_Member
    FOREIGN KEY (MemberId)
    REFERENCES [Identity].Member (MemberId);
GO

ALTER TABLE Operations.Employee
    ADD CONSTRAINT FK_Employee_Warehouse
    FOREIGN KEY (WarehouseId)
    REFERENCES Operations.Warehouse (WarehouseId);
GO

ALTER TABLE Operations.Warehouse
    ADD CONSTRAINT FK_Warehouse_Manager
    FOREIGN KEY (ManagerId)
    REFERENCES Operations.Employee (MemberId);
GO

ALTER TABLE Catalogue.Item
    ADD CONSTRAINT FK_Item_Seller
    FOREIGN KEY (SellerId)
    REFERENCES [Identity].Member (MemberId);
GO

ALTER TABLE Catalogue.Item
    ADD CONSTRAINT FK_Item_Category
    FOREIGN KEY (CategoryCode)
    REFERENCES Catalogue.Category (CategoryCode);
GO

ALTER TABLE Catalogue.Item
    ADD CONSTRAINT FK_Item_Inspector
    FOREIGN KEY (InspectorId)
    REFERENCES Operations.Employee (MemberId);
GO

ALTER TABLE Catalogue.Item
    ADD CONSTRAINT FK_Item_Warehouse
    FOREIGN KEY (WarehouseId)
    REFERENCES Operations.Warehouse (WarehouseId);
GO

ALTER TABLE Catalogue.ItemPhoto
    ADD CONSTRAINT FK_ItemPhoto_Item
    FOREIGN KEY (ItemId)
    REFERENCES Catalogue.Item (ItemId)
    ON DELETE CASCADE;
GO

ALTER TABLE Marketplace.Auction
    ADD CONSTRAINT FK_Auction_Item
    FOREIGN KEY (ItemId)
    REFERENCES Catalogue.Item (ItemId);
GO

ALTER TABLE Marketplace.Bid
    ADD CONSTRAINT FK_Bid_Auction
    FOREIGN KEY (AuctionId)
    REFERENCES Marketplace.Auction (AuctionId);
GO

ALTER TABLE Marketplace.Bid
    ADD CONSTRAINT FK_Bid_Member
    FOREIGN KEY (MemberId)
    REFERENCES [Identity].Member (MemberId);
GO

ALTER TABLE Marketplace.Follow
    ADD CONSTRAINT FK_Follow_Auction
    FOREIGN KEY (AuctionId)
    REFERENCES Marketplace.Auction (AuctionId);
GO

ALTER TABLE Marketplace.Follow
    ADD CONSTRAINT FK_Follow_Member
    FOREIGN KEY (MemberId)
    REFERENCES [Identity].Member (MemberId);
GO