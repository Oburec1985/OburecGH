program CommentInteractionSmoke;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, Classes, SysUtils, Math, uOglChart, uOglChartPage,
 uOglChartAxis, uOglChartRenderer, uOglChartDrawObj, uOglChartTextLabel,
 uOglChartLabelEditListener;
var F:TForm; C:TOglChart; P:TChartPage; A:TChartAxis; L:TChartTextLabel;
 E:TChartLabelEditListener; R0,R1:TChartPixelRect; Renderer:TOpenGLChartRenderer;
 Handled:Boolean; I,X,Y,DX,DY:Integer;
procedure Check(B:Boolean; const Msg:string);
begin if not B then raise Exception.Create(Msg); end;
procedure ResetRect;
begin L.SetFloatRect(0.25,0.25,0.75,0.75); L.Editable:=True; L.CanMove:=True; L.CanResize:=True; end;
procedure RunDrag(AX,AY,ADX,ADY:Integer);
begin
 Handled:=False; E.MouseDown(C,mbLeft,[],AX,AY,Handled);
 E.MouseMove(C,[ssLeft],AX+ADX,AY+ADY,Handled);
 E.MouseUp(C,mbLeft,[],AX+ADX,AY+ADY,Handled);
end;
function CloseEnough(A,B:Integer):Boolean;
begin Result:=Abs(A-B)<=2; end;
begin
 Application.Initialize;
 F:=TForm.Create(nil); E:=TChartLabelEditListener.Create;
 try
  F.SetBounds(100,100,900,650); C:=TOglChart.Create(F); C.Parent:=F; C.Align:=alClient;
  P:=TChartPage.Create; P.Align:=cpaNone; P.SetFloatRect(0,0,1,1); C.Model.AddChild(P);
  A:=TChartAxis.Create; P.AddChild(A); L:=TChartTextLabel.Create; L.CommentStyle:=True; P.AddChild(L);
  F.Show; Application.ProcessMessages; C.Invalidate; Application.ProcessMessages;
  Renderer:=TOpenGLChartRenderer(C.GetRenderer);
  ResetRect; R0:=GetTextLabelPixelRect(L,Renderer,P);
  Check((R0.Right-R0.Left>100) and (R0.Bottom-R0.Top>100),'renderer not initialized');
  for I:=0 to 7 do begin
    ResetRect; R0:=GetTextLabelPixelRect(L,Renderer,P);
    X:=(R0.Left+R0.Right) div 2; Y:=(R0.Top+R0.Bottom) div 2; DX:=0; DY:=0;
    case I of
      0:begin X:=R0.Left; DX:=-15 end;
      1:begin X:=R0.Right; DX:=15 end;
      2:begin Y:=R0.Top; DY:=-15 end;
      3:begin Y:=R0.Bottom; DY:=15 end;
      4:begin X:=R0.Left; Y:=R0.Top; DX:=-15; DY:=-15 end;
      5:begin X:=R0.Right; Y:=R0.Top; DX:=15; DY:=-15 end;
      6:begin X:=R0.Left; Y:=R0.Bottom; DX:=-15; DY:=15 end;
      7:begin X:=R0.Right; Y:=R0.Bottom; DX:=15; DY:=15 end;
    end;
    RunDrag(X,Y,DX,DY); R1:=GetTextLabelPixelRect(L,Renderer,P);
    if DX<0 then Check(CloseEnough(R1.Left,R0.Left+DX) and CloseEnough(R1.Right,R0.Right),'left '+IntToStr(I));
    if DX>0 then Check(CloseEnough(R1.Right,R0.Right+DX) and CloseEnough(R1.Left,R0.Left),'right '+IntToStr(I));
    if DY<0 then Check(CloseEnough(R1.Top,R0.Top+DY) and CloseEnough(R1.Bottom,R0.Bottom),'top '+IntToStr(I));
    if DY>0 then Check(CloseEnough(R1.Bottom,R0.Bottom+DY) and CloseEnough(R1.Top,R0.Top),'bottom '+IntToStr(I));
  end;
  ResetRect; R0:=GetTextLabelPixelRect(L,Renderer,P);
  RunDrag((R0.Left+R0.Right) div 2,(R0.Top+R0.Bottom) div 2,20,10);
  R1:=GetTextLabelPixelRect(L,Renderer,P);
  Check(CloseEnough(R1.Left,R0.Left+20) and CloseEnough(R1.Top,R0.Top+10),'move');
  ResetRect; L.Editable:=False; R0:=GetTextLabelPixelRect(L,Renderer,P);
  RunDrag(R0.Right,(R0.Top+R0.Bottom) div 2,30,0); R1:=GetTextLabelPixelRect(L,Renderer,P);
  Check(R0.Right=R1.Right,'Editable=False');
  ResetRect; L.CanMove:=False; R0:=GetTextLabelPixelRect(L,Renderer,P);
  RunDrag((R0.Left+R0.Right) div 2,(R0.Top+R0.Bottom) div 2,30,10); R1:=GetTextLabelPixelRect(L,Renderer,P);
  Check((R0.Left=R1.Left) and (R0.Top=R1.Top),'CanMove=False');
  ResetRect; L.CanResize:=False; L.CanMove:=False; R0:=GetTextLabelPixelRect(L,Renderer,P);
  RunDrag(R0.Right,(R0.Top+R0.Bottom) div 2,30,0); R1:=GetTextLabelPixelRect(L,Renderer,P);
  Check((R0.Left=R1.Left) and (R0.Right=R1.Right),'CanResize=False');
  ResetRect; L.IsWorldX:=True; L.IsWorldY:=True; L.Axis:=A;
  P.XMinValue:=0; P.XMaxValue:=10; A.MinValue:=0; A.MaxValue:=10;
  L.WorldX:=2; L.WorldY:=8; L.Width:=200; L.Height:=100;
  R0:=GetTextLabelPixelRect(L,Renderer,P);
  RunDrag(R0.Left,R0.Top,-15,-15); R1:=GetTextLabelPixelRect(L,Renderer,P);
  Check(CloseEnough(R1.Left,R0.Left-15) and CloseEnough(R1.Top,R0.Top-15) and
    CloseEnough(R1.Right,R0.Right) and CloseEnough(R1.Bottom,R0.Bottom),'world top-left');
  RunDrag(R1.Right,R1.Bottom,15,15); R0:=GetTextLabelPixelRect(L,Renderer,P);
  Check(CloseEnough(R0.Right,R1.Right+15) and CloseEnough(R0.Bottom,R1.Bottom+15),'world bottom-right');
  RunDrag(R0.Left,R0.Top,1000,1000);
  Check((L.Width=20) and (L.Height=15),'minimum world size');
  WriteLn('PASS: 8 edges/corners, move, world coordinates, minimum size and restrictions');
 finally E.Free; F.Free; end;
end.

