program CommentLabelSmoke;
{$mode objfpc}{$H+}
uses Interfaces, SysUtils, fpjson, uOglChartTextLabel;
var A,B:TChartTextLabel; J:TJSONObject;
begin
 A:=TChartTextLabel.Create; B:=TChartTextLabel.Create; J:=TJSONObject.Create;
 try
  if not A.Editable or A.CommentStyle then Halt(1);
  A.CommentStyle:=True; A.Editable:=False; A.ShowFrame:=False; A.ShowFill:=True;
  A.FrameColor:=$FF123456; A.FillColor:=$FFABCDEF; A.TextAlignment:=ctaRight;
  A.Text:='First'+LineEnding+'Second'; A.Width:=360; A.Height:=80;
  A.SaveJsonAttributes(J); B.LoadJsonAttributes(J);
  if not B.CommentStyle or B.Editable or B.ShowFrame or not B.ShowFill then Halt(2);
  if (B.FrameColor<>A.FrameColor) or (B.FillColor<>A.FillColor) or
     (B.TextAlignment<>ctaRight) or (B.Text<>A.Text) or
     (B.Width<>360) or (B.Height<>80) then Halt(3);
 finally J.Free; B.Free; A.Free; end;
end.
