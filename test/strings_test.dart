import 'package:flutter_test/flutter_test.dart';
import 'package:foodlens/strings.dart';
void main(){
 test('each translated control has a label in each supported language',(){
  addTearDown(()=>language.value=0);
  for(var i=0;i<4;i++){
   language.value=i;
   expect(reportLanguage,['English','Hindi','Hinglish','Bengali'][i]);
   for(final key in translations.keys){
    expect(tr(key).trim(),isNotEmpty);
   }
  }
 });
}
