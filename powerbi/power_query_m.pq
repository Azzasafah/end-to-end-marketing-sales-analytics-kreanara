// Power Query (M) template for loading Kreanara_Looker_Studio_Data.xlsx in Power BI Desktop.
// Update FilePath to match your local repository location.

let
    FilePath = "C:\Users\MSI\Downloads\kreanara\data\processed\Kreanara_Looker_Studio_Data.xlsx",
    Source = Excel.Workbook(File.Contents(FilePath), null, true),

    // Replace "Executive_Client_Health" with any of the five sheets:
    // Executive_Client_Health | Campaign_Channel_Perf | Monthly_Trend | Lead_Funnel_Score | Data_Quality_Audit
    TargetSheet = Source{[Item="Executive_Client_Health", Kind="Sheet"]}[Data],
    PromotedHeaders = Table.PromoteHeaders(TargetSheet, [PromoteAllScalars=true])
in
    PromotedHeaders
