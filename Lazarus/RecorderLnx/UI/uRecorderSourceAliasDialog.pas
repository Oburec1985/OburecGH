unit uRecorderSourceAliasDialog;

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls;

type
  TRecorderSourceAliasDialog = class(TForm)
    btnCancel: TButton;
    btnOk: TButton;
    edAlias: TEdit;
    edSource: TEdit;
    lbAlias: TLabel;
    lbDefault: TLabel;
    lbSource: TLabel;
    procedure FormShow(Sender: TObject);
  public
    function Execute(const ASourceId, AInitialAlias: string;
      out AAlias: string): Boolean;
  end;

function ShowRecorderSourceAliasDialog(AOwner: TComponent;
  const ASourceId, AInitialAlias: string; out AAlias: string): Boolean;

implementation

{$R *.lfm}

procedure TRecorderSourceAliasDialog.FormShow(Sender: TObject);
begin
  edAlias.SetFocus;
  edAlias.SelectAll;
end;

function TRecorderSourceAliasDialog.Execute(const ASourceId,
  AInitialAlias: string; out AAlias: string): Boolean;
begin
  AAlias := AInitialAlias;
  edSource.Text := ASourceId;
  edAlias.Text := AInitialAlias;
  Result := ShowModal = mrOk;
  if Result then AAlias := Trim(edAlias.Text);
end;

function ShowRecorderSourceAliasDialog(AOwner: TComponent;
  const ASourceId, AInitialAlias: string; out AAlias: string): Boolean;
var
  Dialog: TRecorderSourceAliasDialog;
begin
  Dialog := TRecorderSourceAliasDialog.Create(AOwner);
  try
    Result := Dialog.Execute(ASourceId, AInitialAlias, AAlias);
  finally
    Dialog.Free;
  end;
end;

end.
