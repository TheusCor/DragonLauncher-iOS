# Motion: locomoção, GLB e intro

Leia só a seção da tarefa. Referência principal de exportação: [manual glTF do Blender](https://docs.blender.org/manual/en/latest/addons/scene_gltf2.html), escolhendo a versão correspondente ao projeto.

## dragon-animal-locomotion
- Compare de lado com câmera fixa e chão marcado. O focinho deve acompanhar o trajeto e a pata de apoio ficar na mesma marca até levantar, tanto na ida quanto na volta.
- Sincronize comprimento da passada, velocidade e fase. Teste consecutivamente evento de entrada, giro, retorno e emenda do ciclo; uma correção de direção não corrige deslizamento.
- Para o voo, confira tangente da curva, inclinação suave, subida/saída e trecho de planeio. Não mude folhagem nem câmera aprovadas.

## dragon-gltf-pipeline
- Confira orientação, escala, hierarquia, nomes dos clips, ações/NLA e duração. Exporte apenas clips pretendidos e reimporte o GLB em cena limpa. Valide textura, malha, rig, pivô e emendas.
- Compare a prévia Blender com o consumidor nativo. Um MP4 ou GLB correto não comprova a animação em UIKit/Core Animation ou no iPhone.

## dragon-cinematic-intro
- Faça primeiro uma prévia isolada; preserve logo, autoria e som aprovados. Ao integrar, confira abertura a frio, final sem salto, retorno ao app, interrupções e Reduzir Movimento. Valide no iPhone quando houver lote autorizado.
